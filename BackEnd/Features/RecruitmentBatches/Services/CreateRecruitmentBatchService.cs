using System.Data;
using System.Data.Common;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.RecruitmentBatches;

public sealed class CreateRecruitmentBatchService(IStoredProcedureExecutor procedures)
{
    public async Task<CreatedRecruitmentBatch?> CreateAsync(CreateRecruitmentBatchRequest request,
        string userName, CancellationToken cancellationToken)
    {
        SqlParameter[] parameters =
        [
            new("@Code", SqlDbType.NVarChar, 255) { Value = request.Code.Trim() },
            new("@Name", SqlDbType.NVarChar, 255) { Value = request.Name.Trim() },
            new("@Position", SqlDbType.NVarChar, 255) { Value = request.Position.Trim() },
            new("@Quantity", SqlDbType.Int) { Value = request.Quantity },
            new("@StartDate", SqlDbType.Date) { Value = request.StartDate!.Value.ToDateTime(TimeOnly.MinValue) },
            new("@EndDate", SqlDbType.Date) { Value = request.EndDate!.Value.ToDateTime(TimeOnly.MinValue) },
            new("@ExperienceYears", SqlDbType.Decimal) { Precision = 9, Scale = 2, Value = (object?)request.ExperienceYears ?? DBNull.Value },
            new("@CreatedBy", SqlDbType.NVarChar, 255) { Value = userName }
        ];
        var rows = await procedures.QueryAsync("dbo.RecruitmentBatch_CreateDirect", Map, parameters, cancellationToken);
        return rows.SingleOrDefault();
    }

    private static CreatedRecruitmentBatch Map(DbDataReader reader) => new(
        reader.GetInt64(0), reader.GetString(1), reader.GetString(2), reader.GetString(3),
        reader.GetInt32(4), DateOnly.FromDateTime(reader.GetDateTime(5)),
        DateOnly.FromDateTime(reader.GetDateTime(6)), reader.GetString(7),
        reader.IsDBNull(8) ? null : reader.GetDecimal(8));
}
