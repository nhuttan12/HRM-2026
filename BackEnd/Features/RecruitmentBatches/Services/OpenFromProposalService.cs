using System.Data;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.RecruitmentBatches;

public sealed class OpenFromProposalService(IStoredProcedureExecutor procedures)
{
    public async Task<int> OpenAsync(OpenFromProposalRequest request, string userName, CancellationToken ct)
    {
        var result = new SqlParameter("@Result", SqlDbType.Int) { Direction = ParameterDirection.Output };
        SqlParameter[] parameters = [new("@ProposalId", SqlDbType.BigInt) { Value = request.ProposalId },
            new("@Code", SqlDbType.NVarChar, 255) { Value = request.Code.Trim() },
            new("@OpenedBy", SqlDbType.NVarChar, 255) { Value = userName }, result];
        await procedures.ExecuteAsync("dbo.RecruitmentBatch_CreateFromProposal", parameters, ct);
        return (int)result.Value;
    }
}
