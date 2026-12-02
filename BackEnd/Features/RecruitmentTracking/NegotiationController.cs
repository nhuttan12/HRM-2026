using BackEnd.Common.Responses;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BackEnd.Features.RecruitmentTracking;

[ApiController]
[Route("api/recruitment-batches/{batchId:long}/tracking/candidates/{candidateId:long}/negotiation")]
[Authorize(Policy = "RecruitmentBatches.Read.All")]
[Authorize(Policy = "Candidates.Read.All")]
public sealed class NegotiationController(NegotiationService service) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> Get(long batchId, long candidateId, CancellationToken ct)
    {
        var (exists, status) = await service.GetAsync(batchId, candidateId, ct);
        return exists ? Ok(ApiResponse<NegotiationStatus>.Ok(status!)) : NotFound();
    }
    [HttpGet("email-preview")]
    public async Task<IActionResult> Preview(long batchId, long candidateId, CancellationToken ct)
    {
        var preview = await service.PreviewAsync(batchId, candidateId, ct);
        return preview is null ? NotFound() : Ok(ApiResponse<MailPreview>.Ok(preview));
    }
    [HttpPut("response")]
    [Authorize(Policy = "RecruitmentBatches.Write.All")]
    public async Task<IActionResult> RecordResponse(long batchId, long candidateId, RecordResponseRequest request, CancellationToken ct)
    {
        if (request.Accept is null || request.PreviousState is not ("not_sent" or "sent" or "failed" or "accepted" or "declined")) return BadRequest();
        return (await service.RecordResponseAsync(batchId, candidateId, request, User.Identity!.Name!, ct)) switch
        {
            4 => NoContent(), 1 => NotFound(),
            _ => Conflict(ApiResponse<object>.Fail("The candidate is not eligible or the response has changed."))
        };
    }
    [HttpPost("send")]
    [Authorize(Policy = "RecruitmentBatches.Write.All")]
    public async Task<IActionResult> Send(long batchId, long candidateId, SendMailRequest request, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(request.Recipient) || string.IsNullOrWhiteSpace(request.Subject) || string.IsNullOrWhiteSpace(request.Body)) return BadRequest();
        var result = await service.SendAsync(batchId, candidateId, request, ct);
        return result switch {
            4 => NoContent(), 1 => NotFound(),
            5 => StatusCode(503, ApiResponse<object>.Fail("Email sending is not configured.")),
            6 => StatusCode(502, ApiResponse<object>.Fail("Email delivery could not be confirmed. Check the mailbox before retrying.")),
            _ => Conflict(ApiResponse<object>.Fail("The candidate is not eligible or an invitation already exists.")) };
    }
    [HttpPost("onboard")]
    [Authorize(Policy = "RecruitmentBatches.Write.All")]
    [Authorize(Policy = "Employees.Create")]
    public async Task<IActionResult> Onboard(long batchId, long candidateId, CancellationToken ct)
    {
        return (await service.OnboardAsync(batchId, candidateId, User.Identity!.Name!, ct)) switch {
            4 => NoContent(), 1 => NotFound(),
            _ => Conflict(ApiResponse<object>.Fail("Candidate has not accepted or already has an employee record.")) };
    }
}

[ApiController]
[Route("api/offer-response")]
public sealed class OfferResponseController(NegotiationService service) : ControllerBase
{
    [AllowAnonymous]
    [HttpPost]
    public async Task<IActionResult> Respond(ResponseRequest request, CancellationToken ct) =>
        await service.RespondAsync(request, ct) ? NoContent() : BadRequest(ApiResponse<object>.Fail("The link is invalid, expired or already used."));
}
