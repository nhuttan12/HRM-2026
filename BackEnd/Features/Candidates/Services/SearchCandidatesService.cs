using System.Data;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.Candidates;

public sealed class SearchCandidatesService(IStoredProcedureExecutor procedures)
{
    public async Task<(List<CandidateSummary> Items, long Total)> SearchAsync(string keyword, int page, int pageSize, CancellationToken ct)
    {
        var total = new SqlParameter("@Total", SqlDbType.BigInt) { Direction = ParameterDirection.Output };
        SqlParameter[] parameters = [new("@Keyword", SqlDbType.NVarChar, 255) { Value = keyword },
            new("@Page", SqlDbType.Int) { Value = page }, new("@PageSize", SqlDbType.Int) { Value = pageSize }, total];
        var rows = await procedures.QueryAsync("dbo.Candidate_Search", r => new CandidateSummary(r.GetInt64(0), r.GetString(1), r.GetString(2), r.GetString(3), r.GetString(4), r.GetString(5)), parameters, ct);
        return (rows, (long)total.Value);
    }
}
