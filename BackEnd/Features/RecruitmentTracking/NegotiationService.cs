using System.Data;
using System.Net;
using System.Net.Mail;
using System.Security.Cryptography;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.RecruitmentTracking;

public sealed record NegotiationStatus(string State, DateTime? SentAtUtc, DateTime? RespondedAtUtc, string? EmployeeCode, bool Eligible, string? ResponseSource, string? RespondedBy);
public sealed record ResponseRequest(string? Token, bool? Accept);
public sealed record RecordResponseRequest(string? PreviousState, bool? Accept);
public sealed record PreparedMail(string Name, string Email, string BatchName);
public sealed record MailPreview(string Recipient, string Subject, string Body);
public sealed record SendMailRequest(string? Recipient, string? Subject, string? Body);

public sealed class NegotiationService(IStoredProcedureExecutor procedures, IConfiguration config, ILogger<NegotiationService> logger)
{
    public async Task<(bool Exists, NegotiationStatus? Status)> GetAsync(long batchId, long candidateId, CancellationToken ct)
    {
        var exists = Output("@Exists", SqlDbType.Bit);
        SqlParameter[] args = [Id("@BatchId", batchId), Id("@CandidateId", candidateId), exists];
        var rows = await procedures.QueryAsync("dbo.Negotiation_Get", r => new NegotiationStatus(r.GetString(0),
            r.IsDBNull(1) ? null : DateTime.SpecifyKind(r.GetDateTime(1), DateTimeKind.Utc),
            r.IsDBNull(2) ? null : DateTime.SpecifyKind(r.GetDateTime(2), DateTimeKind.Utc),
            r.IsDBNull(3) ? null : r.GetString(3), r.GetBoolean(4), r.IsDBNull(5) ? null : r.GetString(5), r.IsDBNull(6) ? null : r.GetString(6)), args, ct);
        return ((bool)exists.Value, rows.FirstOrDefault());
    }

    private const string MailSubject = "Kết quả phỏng vấn và xác nhận nguyện vọng";
    private static string MailBody(PreparedMail item, string confirmationLink) =>
        $"Chào {item.Name},\n\nBạn đã vượt qua các vòng phỏng vấn của đợt tuyển dụng {item.BatchName}. Vui lòng xác nhận nguyện vọng tại liên kết sau trong vòng 14 ngày:\n\n{confirmationLink}\n\nTrân trọng,\nBộ phận tuyển dụng";

    public async Task<MailPreview?> PreviewAsync(long batchId, long candidateId, CancellationToken ct)
    {
        SqlParameter[] args = [Id("@BatchId", batchId), Id("@CandidateId", candidateId)];
        var rows = await procedures.QueryAsync("dbo.Negotiation_Preview", r => new PreparedMail(r.GetString(0), r.GetString(1), r.GetString(2)), args, ct);
        var item = rows.FirstOrDefault();
        return item is null ? null : new MailPreview(item.Email, MailSubject, MailBody(item, "[Liên kết xác nhận cá nhân sẽ được tạo khi gửi]"));
    }

    public async Task<int> RecordResponseAsync(long batchId, long candidateId, RecordResponseRequest request, string actor, CancellationToken ct)
    {
        var result = Output("@Result", SqlDbType.Int);
        SqlParameter[] args = [Id("@BatchId", batchId), Id("@CandidateId", candidateId),
            new("@PreviousState", SqlDbType.NVarChar, 30) { Value = request.PreviousState! },
            new("@Accept", SqlDbType.Bit) { Value = request.Accept!.Value },
            new("@Actor", SqlDbType.NVarChar, 256) { Value = actor }, result];
        await procedures.ExecuteAsync("dbo.Negotiation_RecordResponse", args, ct);
        return (int)result.Value;
    }

    public bool Configured() => !string.IsNullOrWhiteSpace(config["Email:SmtpHost"]) &&
        !string.IsNullOrWhiteSpace(config["Email:From"]) &&
        (!string.Equals(config["Email:SmtpHost"], "smtp.gmail.com", StringComparison.OrdinalIgnoreCase) ||
         (!string.IsNullOrWhiteSpace(config["Email:SmtpUser"]) && !string.IsNullOrWhiteSpace(config["Email:SmtpPassword"]))) &&
        Uri.TryCreate(config["Email:PublicAppUrl"], UriKind.Absolute, out var uri) &&
        uri.Scheme == Uri.UriSchemeHttps && string.IsNullOrEmpty(uri.UserInfo) &&
        string.IsNullOrEmpty(uri.Query) && string.IsNullOrEmpty(uri.Fragment);

    public async Task<int> SendAsync(long batchId, long candidateId, SendMailRequest request, CancellationToken ct)
    {
        if (!Configured()) return 5;
        var rawToken = RandomNumberGenerator.GetBytes(32);
        var token = Convert.ToBase64String(rawToken).TrimEnd('=').Replace('+', '-').Replace('/', '_');
        var hash = SHA256.HashData(rawToken);
        var result = Output("@Result", SqlDbType.Int);
        SqlParameter[] args = [Id("@BatchId", batchId), Id("@CandidateId", candidateId), Hash(hash),
            new("@ExpiresAtUtc", SqlDbType.DateTime2) { Value = DateTime.UtcNow.AddDays(14) }, result];
        var rows = await procedures.QueryAsync("dbo.Negotiation_Prepare", r => new PreparedMail(r.GetString(0), r.GetString(1), r.GetString(2)), args, ct);
        var code = (int)result.Value;
        if (code != 4) return code;
        var sent = false;
        try
        {
            var item = rows.Single();
            var expectedBody = MailBody(item, "[Liên kết xác nhận cá nhân sẽ được tạo khi gửi]");
            if (request.Recipient != item.Email || request.Subject != MailSubject || request.Body != expectedBody) return 3;
            var root = config["Email:PublicAppUrl"]!.TrimEnd('/');
            using var message = new MailMessage(new MailAddress(config["Email:From"]!), new MailAddress(item.Email))
            {
                Subject = MailSubject,
                Body = MailBody(item, $"{root}/offer-response#token={token}"),
                IsBodyHtml = false
            };
            using var smtp = new SmtpClient(config["Email:SmtpHost"]!, config.GetValue("Email:SmtpPort", 587)) { EnableSsl = true };
            if (!string.IsNullOrEmpty(config["Email:SmtpUser"]))
                smtp.Credentials = new NetworkCredential(config["Email:SmtpUser"], config["Email:SmtpPassword"]);
            await smtp.SendMailAsync(message, ct);
            sent = true;
        }
        catch (Exception ex) when (ex is SmtpException or FormatException or InvalidOperationException or OperationCanceledException)
        {
            logger.LogWarning("Could not confirm delivery of a recruitment message. Error type: {ErrorType}", ex.GetType().Name);
        }
        finally
        {
            SqlParameter[] finish = [Id("@BatchId", batchId), Id("@CandidateId", candidateId), Hash(hash), new("@Sent", SqlDbType.Bit) { Value = sent }];
            await procedures.ExecuteAsync("dbo.Negotiation_FinishSend", finish, CancellationToken.None);
        }
        return sent ? 4 : 6;
    }

    public async Task<bool> RespondAsync(ResponseRequest request, CancellationToken ct)
    {
        if (request.Accept is null || request.Token is null || request.Token.Length != 43 || request.Token.Any(c => !char.IsAsciiLetterOrDigit(c) && c != '-' && c != '_')) return false;
        byte[] raw;
        try { raw = Convert.FromBase64String(request.Token.Replace('-', '+').Replace('_', '/') + "="); }
        catch (FormatException) { return false; }
        if (raw.Length != 32) return false;
        var result = Output("@Result", SqlDbType.Int);
        SqlParameter[] args = [Hash(SHA256.HashData(raw)), new("@Accept", SqlDbType.Bit) { Value = request.Accept.Value }, result];
        await procedures.ExecuteAsync("dbo.Negotiation_Respond", args, ct);
        return (int)result.Value == 1;
    }

    public async Task<int> OnboardAsync(long batchId, long candidateId, string actor, CancellationToken ct)
    {
        var result = Output("@Result", SqlDbType.Int);
        SqlParameter[] args = [Id("@BatchId", batchId), Id("@CandidateId", candidateId), new("@CreatedBy", SqlDbType.NVarChar, 256) { Value = actor }, result];
        await procedures.ExecuteAsync("dbo.Negotiation_Onboard", args, ct);
        return (int)result.Value;
    }
    private static SqlParameter Id(string name, long value) => new(name, SqlDbType.BigInt) { Value = value };
    private static SqlParameter Hash(byte[] value) => new("@TokenHash", SqlDbType.VarBinary, 32) { Value = value };
    private static SqlParameter Output(string name, SqlDbType type) => new(name, type) { Direction = ParameterDirection.Output };
}
