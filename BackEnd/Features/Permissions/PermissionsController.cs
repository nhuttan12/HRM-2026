using System.ComponentModel.DataAnnotations;
using System.Data;
using BackEnd.Common.Data;
using BackEnd.Common.Responses;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.Permissions;

public sealed record PermissionGrant(int RoleId, string RoleName, int PermissionId, string Code, string? Description, bool Granted, bool Editable);
public sealed class SetPermissionRequest { [Range(1, int.MaxValue)] public int PermissionId { get; init; } [Required] public bool? Granted { get; init; } }

[ApiController]
[Route("api/role-permissions")]
[Authorize(Policy = "Roles.Manage")]
public sealed class PermissionsController(PermissionService service) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> List(CancellationToken ct)
    {
        var items = await service.ListAsync(ct);
        return Ok(ApiResponse<PermissionGrant>.OkPage(items, 1, Math.Max(1, items.Count), items.Count));
    }

    [HttpPut("{roleId:int}")]
    public async Task<IActionResult> Set(int roleId, SetPermissionRequest request, [FromHeader(Name = "X-CSRF-TOKEN")] string csrfToken, CancellationToken ct)
    {
        if (roleId < 1) return BadRequest();
        var result = await service.SetAsync(roleId, request, ct);
        return result switch { 1 => NoContent(), 2 => Conflict(ApiResponse<object>.Fail("Administrator permissions cannot be changed.", traceId: HttpContext.TraceIdentifier)), _ => NotFound(ApiResponse<object>.Fail("Role or permission not found.", traceId: HttpContext.TraceIdentifier)) };
    }
}
