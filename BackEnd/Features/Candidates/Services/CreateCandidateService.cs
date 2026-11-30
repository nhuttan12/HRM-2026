using System.Data;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.Candidates;

public sealed class CreateCandidateService(IStoredProcedureExecutor procedures)
{
    public async Task<CreatedCandidate?> CreateAsync(CreateCandidateRequest request, CancellationToken ct)
    {
        var id = new SqlParameter("@Id", SqlDbType.BigInt) { Direction = ParameterDirection.Output };
        SqlParameter[] parameters = [new("@CandidateCode", SqlDbType.NVarChar, 255) { Value = request.CandidateCode.Trim() },
            new("@FullName", SqlDbType.NVarChar, 255) { Value = request.FullName.Trim() },
            new("@Email", SqlDbType.NVarChar, 255) { Value = request.Email.Trim() },
            new("@Phone", SqlDbType.NVarChar, 255) { Value = request.Phone.Trim() },
            new("@Position", SqlDbType.NVarChar, 255) { Value = request.Position.Trim() },
            new("@ApplicationDate", SqlDbType.Date) { Value = request.ApplicationDate!.Value.ToDateTime(TimeOnly.MinValue) },
            new("@EducationLevel", SqlDbType.NVarChar, 255) { Value = request.EducationLevel.Trim() }, id];
        await procedures.ExecuteAsync("dbo.Candidate_Create", parameters, ct);
        return id.Value is DBNull ? null : new CreatedCandidate((long)id.Value, request.CandidateCode.Trim());
    }
}
