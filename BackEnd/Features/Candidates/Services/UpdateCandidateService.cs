using System.Data;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.Candidates;

public sealed class UpdateCandidateService(IStoredProcedureExecutor procedures)
{
    public async Task<bool> UpdateAsync(string code, UpdateCandidateRequest request, CancellationToken ct)
    {
        var result = new SqlParameter("@Updated", SqlDbType.Bit) { Direction = ParameterDirection.Output };
        SqlParameter[] parameters = [new("@Code", SqlDbType.NVarChar, 255) { Value = code },
            new("@FullName", SqlDbType.NVarChar, 255) { Value = request.FullName.Trim() },
            new("@Email", SqlDbType.NVarChar, 255) { Value = request.Email.Trim() },
            new("@Phone", SqlDbType.NVarChar, 255) { Value = request.Phone.Trim() },
            new("@Position", SqlDbType.NVarChar, 255) { Value = request.Position.Trim() },
            new("@ApplicationDate", SqlDbType.Date) { Value = request.ApplicationDate!.Value.ToDateTime(TimeOnly.MinValue) },
            new("@EducationLevel", SqlDbType.NVarChar, 255) { Value = request.EducationLevel.Trim() }, result];
        await procedures.ExecuteAsync("dbo.Candidate_Update", parameters, ct);
        return (bool)result.Value;
    }
}
