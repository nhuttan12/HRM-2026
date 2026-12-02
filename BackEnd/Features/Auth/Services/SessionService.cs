using System.Data;
using System.Data.Common;
using BackEnd.Common.Data;
using Microsoft.Data.SqlClient;

namespace BackEnd.Features.Auth;

// Manages database-backed sessions and retrieves the user's roles for a valid session.
public sealed class SessionService(IStoredProcedureExecutor procedures)
{
    public async Task<Guid> CreateAsync(long userId, DateTime expiry, CancellationToken cancellationToken)
    {
        // Generate the identifier here so the same value can be included in the JWT.
        var sessionId = Guid.NewGuid();
        SqlParameter[] parameters =
        [
            new("@UserId", SqlDbType.BigInt) { Value = userId },
            new("@SessionId", SqlDbType.UniqueIdentifier) { Value = sessionId },
            new("@ExpiresAtUtc", SqlDbType.DateTime2) { Value = expiry }
        ];
        await procedures.ExecuteAsync("dbo.Auth_CreateSession", parameters, cancellationToken);
        return sessionId;
    }

    public async Task<List<string>?> GetRolesAsync(long userId, Guid sessionId, CancellationToken cancellationToken)
    {
        SqlParameter[] parameters =
        [
            new("@UserId", SqlDbType.BigInt) { Value = userId },
            new("@SessionId", SqlDbType.UniqueIdentifier) { Value = sessionId }
        ];
        var roles = await procedures.QueryAsync("dbo.Auth_GetSessionRoles", MapRole, parameters, cancellationToken);
        // No rows means an invalid session; a NULL role means a valid session without roles.
        return roles.Count == 0 ? null : roles.OfType<string>().ToList();
    }

    public async Task RevokeAsync(long userId, Guid sessionId, CancellationToken cancellationToken)
    {
        // Revocation makes this session unusable even if its JWT has not expired yet.
        SqlParameter[] parameters =
        [
            new("@UserId", SqlDbType.BigInt) { Value = userId },
            new("@SessionId", SqlDbType.UniqueIdentifier) { Value = sessionId }
        ];
        await procedures.ExecuteAsync("dbo.Auth_RevokeSession", parameters, cancellationToken);
    }

    public async Task<List<string>> GetPermissionsAsync(long userId, CancellationToken cancellationToken)
    {
        SqlParameter[] parameters = [new("@UserId", SqlDbType.BigInt) { Value = userId }];
        return await procedures.QueryAsync("dbo.Auth_GetPermissions", reader => reader.GetString(0), parameters, cancellationToken);
    }

    private static string? MapRole(DbDataReader reader) =>
        reader.IsDBNull(0) ? null : reader.GetString(0);
}
