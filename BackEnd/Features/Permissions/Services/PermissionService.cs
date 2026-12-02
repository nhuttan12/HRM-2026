using System.Data;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.Permissions;

public sealed class PermissionService(IStoredProcedureExecutor procedures)
{
    public async Task<List<PermissionGrant>> ListAsync(CancellationToken ct)
    {
        return await procedures.QueryAsync("dbo.RolePermission_List", r => new PermissionGrant(r.GetInt32(0), r.GetString(1), r.GetInt32(2), r.GetString(3), r.IsDBNull(4) ? null : r.GetString(4), r.GetBoolean(5), r.GetBoolean(6)), [], ct);
    }

    public async Task<int> SetAsync(int roleId, SetPermissionRequest request, CancellationToken ct)
    {
        var result = new SqlParameter("@Result", SqlDbType.Int) { Direction = ParameterDirection.Output };
        SqlParameter[] parameters = [new("@RoleId", SqlDbType.Int) { Value = roleId }, new("@PermissionId", SqlDbType.Int) { Value = request.PermissionId }, new("@Granted", SqlDbType.Bit) { Value = request.Granted!.Value }, result];
        await procedures.ExecuteAsync("dbo.RolePermission_Set", parameters, ct);
        return (int)result.Value;
    }
}
