using System.Data;
using System.Data.Common;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.RecruitmentBatches;

public sealed class ListRecruitmentService(IStoredProcedureExecutor procedures)
{
    public async Task<List<RecruitmentItem>> ListAsync(bool proposals, CancellationToken ct)
    {
        SqlParameter[] parameters = [new("@Proposals", SqlDbType.Bit) { Value = proposals }];
        return await procedures.QueryAsync("dbo.Recruitment_List", Map, parameters, ct);
    }

    internal static RecruitmentItem Map(DbDataReader r) => new(r.GetInt64(0), r.GetString(1), r.GetString(2), r.GetString(3), r.GetInt32(4), DateOnly.FromDateTime(r.GetDateTime(5)), DateOnly.FromDateTime(r.GetDateTime(6)), r.GetString(7), r.IsDBNull(8) ? null : r.GetDecimal(8));
}
