using System.Data;
using System.Text.Json;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.Candidates;

public sealed class GetCandidateService(IStoredProcedureExecutor procedures)
{
    public async Task<CandidateDetail?> GetAsync(string code, CancellationToken ct)
    {
        SqlParameter[] parameters = [new("@Code", SqlDbType.NVarChar, 255) { Value = code }];
        var rows = await procedures.QueryAsync("dbo.Candidate_GetByCode", r => r.IsDBNull(0) ? null : r.GetString(0), parameters, ct);
        var json = rows.SingleOrDefault();
        return json is null ? null : JsonSerializer.Deserialize<CandidateDetail>(json, JsonSerializerOptions.Web);
    }
}
