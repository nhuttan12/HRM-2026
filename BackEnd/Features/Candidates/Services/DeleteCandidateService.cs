using System.Data;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.Candidates;

public sealed class DeleteCandidateService(IStoredProcedureExecutor procedures)
{
    public async Task<int> DeleteAsync(long id, CancellationToken ct)
    {
        var result = new SqlParameter("@Result", SqlDbType.Int) { Direction = ParameterDirection.Output };
        SqlParameter[] parameters = [new("@Id", SqlDbType.BigInt) { Value = id }, result];
        await procedures.ExecuteAsync("dbo.Candidate_Delete", parameters, ct);
        return (int)result.Value;
    }
}
