using BackEnd.Common.Responses;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BackEnd.Features.RecruitmentTracking;

[ApiController]
[Route("api/recruitment-batches/{batchId:long}/tracking")]
[Authorize(Policy = "RecruitmentBatches.Read.All")]
[Authorize(Policy = "Candidates.Read.All")]
public sealed class RecruitmentTrackingController(RecruitmentTrackingService service) : ControllerBase
{
    private static readonly HashSet<string> Stages = ["new", "screening", "interview", "offer", "hired"];
    private static readonly HashSet<string> Statuses = ["Đang chờ duyệt", "Đã đậu", "Đã rớt", "Đã bỏ phỏng vấn"];

    [HttpGet("candidates")]
    public async Task<IActionResult> List(long batchId, CancellationToken ct)
    {
        var (exists, items) = await service.ListAsync(batchId, ct);
        return exists ? Ok(ApiResponse<TrackingCandidate>.OkPage(items, 1, Math.Max(1, items.Count), items.Count)) : NotFound();
    }

    [HttpPost("candidates")]
    [Authorize(Policy = "RecruitmentBatches.Write.All")]
    public async Task<IActionResult> Add(long batchId, AddCandidatesRequest request, CancellationToken ct)
    {
        var ids = request.CandidateIds;
        if (ids is null || ids.Length is < 1 or > 100 || ids.Any(id => id <= 0) || ids.Distinct().Count() != ids.Length) return BadRequest();
        return Result(await service.AddAsync(batchId, ids, ct));
    }

    [HttpPut("candidates/{candidateId:long}/stage")]
    [Authorize(Policy = "RecruitmentBatches.Write.All")]
    public async Task<IActionResult> Move(long batchId, long candidateId, MoveCandidateRequest request, CancellationToken ct)
    {
        if (request.Stage is null || request.PreviousStage is null || !Stages.Contains(request.Stage) || !Stages.Contains(request.PreviousStage)) return BadRequest();
        return Result(await service.MoveAsync(batchId, candidateId, request, ct));
    }

    [HttpGet("candidates/{candidateId:long}/rounds")]
    public async Task<IActionResult> Rounds(long batchId, long candidateId, CancellationToken ct)
    {
        var (exists, items) = await service.RoundsAsync(batchId, candidateId, ct);
        return exists ? Ok(ApiResponse<TrackingRound>.OkPage(items, 1, Math.Max(1, items.Count), items.Count)) : NotFound();
    }

    [HttpPut("candidates/{candidateId:long}/rounds/{roundId:long}")]
    [Authorize(Policy = "RecruitmentBatches.Write.All")]
    public async Task<IActionResult> UpdateRound(long batchId, long candidateId, long roundId, UpdateRoundRequest request, CancellationToken ct)
    {
        if (request.Status is null || request.PreviousStatus is null || !Statuses.Contains(request.Status) || !Statuses.Contains(request.PreviousStatus) || request.Interviewer?.Length > 255) return BadRequest();
        return Result(await service.UpdateRoundAsync(batchId, candidateId, roundId, request, ct));
    }

    private IActionResult Result(int result) => result switch
    {
        4 => NoContent(),
        1 => NotFound(),
        2 => Conflict(ApiResponse<object>.Fail("Recruitment batch is closed.", traceId: HttpContext.TraceIdentifier)),
        _ => Conflict(ApiResponse<object>.Fail("Data changed or a candidate is already in this batch. Reload and try again.", traceId: HttpContext.TraceIdentifier))
    };
}
