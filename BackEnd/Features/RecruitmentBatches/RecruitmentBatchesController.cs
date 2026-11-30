using BackEnd.Common.Responses;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BackEnd.Features.RecruitmentBatches;

[ApiController]
[Route("api/recruitment-batches")]
[Consumes("application/json")]
[Produces("application/json")]
[Authorize(Policy = "RecruitmentBatches.Create")]
public sealed class RecruitmentBatchesController(CreateRecruitmentBatchService service) : ControllerBase
{
    [HttpPost]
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
