using System.Data;
using BackEnd.Common.Data;
using Microsoft.AspNetCore.Identity;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.Auth;

public enum RegistrationStatus { Success, InvalidInput, UserNameExists }

// Validates registration input and creates an account through a stored procedure.
public sealed class RegistrationService(
    IStoredProcedureExecutor procedures,
    IPasswordHasher<AuthUser> hasher)
{
    public async Task<RegistrationStatus> RegisterAsync(RegisterRequest request, CancellationToken cancellationToken)
    {
        // Apply the same limits to every client, including direct API callers.
        if (string.IsNullOrWhiteSpace(request.UserName) || request.UserName.Trim().Length > 256 ||
            string.IsNullOrWhiteSpace(request.Password) || request.Password.Length < 12 || request.Password.Length > 1024)
        {
            return RegistrationStatus.InvalidInput;
        }

        // Store an Identity password hash rather than the submitted plaintext password.
        var name = request.UserName.Trim();
        var user = new AuthUser(0, name, "", true, 0, null);
        var passwordHash = hasher.HashPassword(user, request.Password);
        var created = new SqlParameter("@Created", SqlDbType.Bit) { Direction = ParameterDirection.Output };

        SqlParameter[] parameters =
        [
            new("@UserName", SqlDbType.NVarChar, -1) { Value = name },
            new("@NormalizedUserName", SqlDbType.NVarChar, -1) { Value = name.ToUpperInvariant() },
            new("@PasswordHash", SqlDbType.NVarChar, -1) { Value = passwordHash },
            created
        ];

        // The procedure checks username uniqueness and reports whether the account was created.
        await procedures.ExecuteAsync("dbo.Auth_RegisterUser", parameters, cancellationToken);

        return created.Value is true ? RegistrationStatus.Success : RegistrationStatus.UserNameExists;
    }
}
