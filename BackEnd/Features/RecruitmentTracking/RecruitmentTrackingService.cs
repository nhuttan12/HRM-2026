using System.Data;
using System.Text.Json;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.RecruitmentTracking;

public sealed record TrackingCandidate(long Id, string CandidateCode, string FullName, string Email, string Phone, string Position, string StageCode, string RecruitmentStatus, string Interviewer, DateTime? InterviewDate);
public sealed record TrackingRound(long Id, string Name, string Interviewer, DateTime? InterviewDate, string Status);
public sealed record AddCandidatesRequest(long[]? CandidateIds);
public sealed record MoveCandidateRequest(string? PreviousStage, string? Stage);
public sealed record UpdateRoundRequest(string? PreviousStatus, string? Status, bool UpdateSchedule = false, string? Interviewer = null, DateTime? InterviewDate = null);

public sealed class RecruitmentTrackingService(IStoredProcedureExecutor procedures)
{
    public async Task<(bool Exists, List<TrackingCandidate> Items)> ListAsync(long batchId, CancellationToken ct)
    {
        var exists = Output("@Exists", SqlDbType.Bit);
        SqlParameter[] args = [Id("@BatchId", batchId), exists];
        var items = await procedures.QueryAsync("dbo.Tracking_ListCandidates", r => new TrackingCandidate(
            r.GetInt64(0), r.GetString(1), r.GetString(2), r.GetString(3), r.GetString(4), r.GetString(5), r.GetString(6), r.GetString(7), r.GetString(8), r.IsDBNull(9) ? null : r.GetDateTime(9)), args, ct);
        return ((bool)exists.Value, items);
    }

    public async Task<(bool Exists, List<TrackingRound> Items)> RoundsAsync(long batchId, long candidateId, CancellationToken ct)
    {
        var exists = Output("@Exists", SqlDbType.Bit);
        SqlParameter[] args = [Id("@BatchId", batchId), Id("@CandidateId", candidateId), exists];
        var items = await procedures.QueryAsync("dbo.Tracking_ListRounds", r => new TrackingRound(
            r.GetInt64(0), r.GetString(1), r.GetString(2), r.IsDBNull(3) ? null : r.GetDateTime(3), r.GetString(4)), args, ct);
        return ((bool)exists.Value, items);
    }

    public async Task<int> AddAsync(long batchId, long[] ids, CancellationToken ct)
    {
        var result = Output("@Result", SqlDbType.Int);
        SqlParameter[] args = [Id("@BatchId", batchId), new("@CandidateIds", SqlDbType.NVarChar, -1) { Value = JsonSerializer.Serialize(ids) }, result];
        await procedures.ExecuteAsync("dbo.Tracking_AddCandidates", args, ct);
        return (int)result.Value;
    }

    public async Task<int> MoveAsync(long batchId, long candidateId, MoveCandidateRequest request, CancellationToken ct)
    {
        var result = Output("@Result", SqlDbType.Int);
        SqlParameter[] args = [Id("@BatchId", batchId), Id("@CandidateId", candidateId), Text("@PreviousStage", request.PreviousStage!), Text("@Stage", request.Stage!), result];
        await procedures.ExecuteAsync("dbo.Tracking_MoveCandidate", args, ct);
        return (int)result.Value;
    }

    public async Task<int> UpdateRoundAsync(long batchId, long candidateId, long roundId, UpdateRoundRequest request, CancellationToken ct)
    {
        var result = Output("@Result", SqlDbType.Int);
        SqlParameter[] args = [Id("@BatchId", batchId), Id("@CandidateId", candidateId), Id("@RoundId", roundId), Text("@PreviousStatus", request.PreviousStatus!), Text("@Status", request.Status!), result,
            new("@UpdateSchedule", SqlDbType.Bit) { Value = request.UpdateSchedule },
            new("@Interviewer", SqlDbType.NVarChar, 255) { Value = (object?)request.Interviewer?.Trim() ?? DBNull.Value },
            new("@InterviewDate", SqlDbType.DateTime2) { Value = (object?)request.InterviewDate ?? DBNull.Value }];
        await procedures.ExecuteAsync("dbo.Tracking_UpdateRoundStatus", args, ct);
        return (int)result.Value;
    }

    private static SqlParameter Id(string name, long value) => new(name, SqlDbType.BigInt) { Value = value };
    private static SqlParameter Text(string name, string value) => new(name, SqlDbType.NVarChar, 255) { Value = value };
    private static SqlParameter Output(string name, SqlDbType type) => new(name, type) { Direction = ParameterDirection.Output };
}
