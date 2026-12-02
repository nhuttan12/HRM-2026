using System.Data;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.RecruitmentBatches;

public sealed class CreateProposalService(IStoredProcedureExecutor procedures)
{
    public async Task<RecruitmentItem?> CreateAsync(CreateRecruitmentBatchRequest request, CancellationToken ct)
    {
        SqlParameter[] parameters = [new("@Code", SqlDbType.NVarChar, 255) { Value = request.Code.Trim() },
            new("@Name", SqlDbType.NVarChar, 255) { Value = request.Name.Trim() },
            new("@Position", SqlDbType.NVarChar, 255) { Value = request.Position.Trim() },
            new("@Quantity", SqlDbType.Int) { Value = request.Quantity },
            new("@StartDate", SqlDbType.Date) { Value = request.StartDate!.Value.ToDateTime(TimeOnly.MinValue) },
            new("@EndDate", SqlDbType.Date) { Value = request.EndDate!.Value.ToDateTime(TimeOnly.MinValue) },
            new("@ExperienceYears", SqlDbType.Decimal) { Precision = 9, Scale = 2, Value = (object?)request.ExperienceYears ?? DBNull.Value }];
        var rows = await procedures.QueryAsync("dbo.RecruitmentProposal_Create", ListRecruitmentService.Map, parameters, ct);
        return rows.SingleOrDefault();
    }
}
