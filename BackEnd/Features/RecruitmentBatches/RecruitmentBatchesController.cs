using BackEnd.Common.Responses;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BackEnd.Features.RecruitmentBatches;

[ApiController]
[Route("api/recruitment-batches")]
[Produces("application/json")]
[Authorize]
public sealed class RecruitmentBatchesController(CreateRecruitmentBatchService service,
    ListRecruitmentService list, CreateProposalService proposal, OpenFromProposalService open) : ControllerBase
{
    [HttpGet]
    [Authorize(Policy = "RecruitmentBatches.Read.All")]
    public async Task<IActionResult> List(CancellationToken ct)
    {
        var items = await list.ListAsync(false, ct);
        return Ok(ApiResponse<RecruitmentItem>.OkPage(items, 1, Math.Max(items.Count, 1), items.Count));
    }

    [HttpGet("proposals")]
    [Authorize(Policy = "RecruitmentBatches.Read.All")]
    public async Task<IActionResult> Proposals(CancellationToken ct)
    {
        var items = await list.ListAsync(true, ct);
        return Ok(ApiResponse<RecruitmentItem>.OkPage(items, 1, Math.Max(items.Count, 1), items.Count));
    }

    [HttpPost("proposals")]
    [Authorize(Policy = "RecruitmentBatches.Create")]
    public async Task<IActionResult> CreateProposal(CreateRecruitmentBatchRequest request,
        [FromHeader(Name = "X-CSRF-TOKEN")] string csrfToken, CancellationToken ct)
    {
        var created = await proposal.CreateAsync(request, ct);
        return created is null ? Conflict(ApiResponse<object>.Fail("Proposal code already exists.", traceId: HttpContext.TraceIdentifier)) : StatusCode(201, ApiResponse<RecruitmentItem>.Ok(created));
    }

    [HttpPost("from-proposal")]
    [Authorize(Policy = "RecruitmentBatches.Create")]
    public async Task<IActionResult> OpenFromProposal(OpenFromProposalRequest request,
        [FromHeader(Name = "X-CSRF-TOKEN")] string csrfToken, CancellationToken ct)
    {
        var result = await open.OpenAsync(request, User.Identity!.Name!, ct);
        return result switch
        {
            1 => NoContent(),
            2 => NotFound(ApiResponse<object>.Fail("Proposal not found.", traceId: HttpContext.TraceIdentifier)),
            3 => Conflict(ApiResponse<object>.Fail("Proposal has already been opened.", traceId: HttpContext.TraceIdentifier)),
            _ => Conflict(ApiResponse<object>.Fail("Recruitment batch code already exists.", traceId: HttpContext.TraceIdentifier))
        };
    }
    [HttpPost]
    [Authorize(Policy = "RecruitmentBatches.Create")]
    [ProducesResponseType(typeof(ApiResponse<CreatedRecruitmentBatch>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status409Conflict)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> Create(CreateRecruitmentBatchRequest request,
        [FromHeader(Name = "X-CSRF-TOKEN")] string csrfToken, CancellationToken cancellationToken)
    {
        var batch = await service.CreateAsync(request, User.Identity!.Name!, cancellationToken);
        if (batch is null)
            return Conflict(ApiResponse<object>.Fail("Recruitment batch code already exists.", traceId: HttpContext.TraceIdentifier));
        return StatusCode(StatusCodes.Status201Created, ApiResponse<CreatedRecruitmentBatch>.Ok(batch));
    }
}
