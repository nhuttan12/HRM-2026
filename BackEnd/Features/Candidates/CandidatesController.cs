using BackEnd.Common.Responses;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BackEnd.Features.Candidates;

[ApiController]
[Route("api/candidates")]
[Produces("application/json")]
public sealed class CandidatesController(SearchCandidatesService search, GetCandidateService get,
    CreateCandidateService create, UpdateCandidateService update, DeleteCandidateService delete) : ControllerBase
{
    /// <summary>Search candidate profiles by name, candidate code or email.</summary>
    /// <param name="keyword">Literal partial match, e.g. An, UV001 or an@example.com. Empty returns all profiles.</param>
    /// <param name="page">One-based page number.</param>
    /// <param name="pageSize">Number of profiles per page (1–100).</param>
    /// <param name="ct">Request cancellation token.</param>
    [HttpGet]
    [Authorize(Policy = "Candidates.Read.All")]
    [ProducesResponseType(typeof(ApiResponse<IReadOnlyList<CandidateSummary>>), 200)]
    [ProducesResponseType(typeof(ApiResponse<object>), 400)]
    public async Task<IActionResult> Search([FromQuery] string? keyword = null, [FromQuery] int page = 1, [FromQuery] int pageSize = 25, CancellationToken ct = default)
    {
        keyword = keyword?.Trim() ?? "";
        if (keyword.Length > 255 || page < 1 || pageSize is < 1 or > 100 || page > int.MaxValue / pageSize)
            return BadRequest(ApiResponse<object>.Fail("Invalid search or pagination parameters.", traceId: HttpContext.TraceIdentifier));
        var result = await search.SearchAsync(keyword, page, pageSize, ct);
        return Ok(ApiResponse<CandidateSummary>.OkPage(result.Items, page, pageSize, result.Total));
    }

    /// <summary>Load a candidate profile and its related sections by code.</summary>
    [HttpGet("{code}")]
    [Authorize(Policy = "Candidates.Read.All")]
    [ProducesResponseType(typeof(ApiResponse<CandidateDetail>), 200)]
    [ProducesResponseType(typeof(ApiResponse<object>), 404)]
    public async Task<IActionResult> Get(string code, CancellationToken ct)
    {
        if (code.Length > 255) return BadRequest();
        var candidate = await get.GetAsync(code, ct);
        return candidate is null ? NotFound(ApiResponse<object>.Fail("Candidate not found.", traceId: HttpContext.TraceIdentifier)) : Ok(ApiResponse<CandidateDetail>.Ok(candidate));
    }

    /// <summary>Create a candidate's basic profile.</summary>
    /// <remarks>Example: { "candidateCode": "UV001", "fullName": "Nguyen Van An", "email": "an@example.com", "phone": "0901234567", "position": "Developer", "applicationDate": "2026-12-01", "educationLevel": "University" }. Requires a current CSRF token.</remarks>
    [HttpPost]
    [Consumes("application/json")]
    [Authorize(Policy = "Candidates.Create")]
    [ProducesResponseType(typeof(ApiResponse<CreatedCandidate>), 201)]
    [ProducesResponseType(typeof(ApiResponse<object>), 400)]
    [ProducesResponseType(typeof(ApiResponse<object>), 409)]
    public async Task<IActionResult> Create(CreateCandidateRequest request, [FromHeader(Name = "X-CSRF-TOKEN")] string csrfToken, CancellationToken ct)
    {
        var result = await create.CreateAsync(request, ct);
        return result is null ? Conflict(ApiResponse<object>.Fail("Candidate code already exists.", traceId: HttpContext.TraceIdentifier)) : StatusCode(201, ApiResponse<CreatedCandidate>.Ok(result));
    }

    /// <summary>Update the basic fields of a candidate profile by code.</summary>
    [HttpPut("{code}")]
    [Authorize(Policy = "Candidates.Write.All")]
    [ProducesResponseType(204)]
    [ProducesResponseType(typeof(ApiResponse<object>), 400)]
    [ProducesResponseType(typeof(ApiResponse<object>), 404)]
    public async Task<IActionResult> Update(string code, UpdateCandidateRequest request, [FromHeader(Name = "X-CSRF-TOKEN")] string csrfToken, CancellationToken ct)
    {
        if (code.Length > 255) return BadRequest();
        return await update.UpdateAsync(code, request, ct) ? NoContent() : NotFound(ApiResponse<object>.Fail("Candidate not found.", traceId: HttpContext.TraceIdentifier));
    }

    /// <summary>Delete a candidate and their profile sections.</summary>
    /// <remarks>Returns 409 if the candidate is linked to a recruitment batch; recruitment history is preserved. Requires a CSRF token.</remarks>
    [HttpDelete("{id:long}")]
    [Authorize(Policy = "Candidates.Write.All")]
    [ProducesResponseType(204)]
    [ProducesResponseType(typeof(ApiResponse<object>), 404)]
    [ProducesResponseType(typeof(ApiResponse<object>), 409)]
    public async Task<IActionResult> Delete(long id, [FromHeader(Name = "X-CSRF-TOKEN")] string csrfToken, CancellationToken ct)
    {
        var result = await delete.DeleteAsync(id, ct);
        return result switch { 1 => NoContent(), 2 => Conflict(ApiResponse<object>.Fail("Candidate is linked to a recruitment batch.", traceId: HttpContext.TraceIdentifier)), _ => NotFound(ApiResponse<object>.Fail("Candidate not found.", traceId: HttpContext.TraceIdentifier)) };
    }
}
