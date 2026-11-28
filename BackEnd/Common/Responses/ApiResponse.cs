namespace BackEnd.Common.Responses;

public sealed record ApiResponse<T>(
    bool Success, T? Data, Pagination Pagination, string? Message, object? Errors, string? TraceId)
{
    public static ApiResponse<T> Ok(T data, string? message = null) =>
        new(true, data, new Pagination(1, 1, data is null ? 0 : 1), message, null, null);

    public static ApiResponse<IReadOnlyList<T>> OkPage(
        IReadOnlyList<T> items, int page, int pageSize, long totalItems, string? message = null)
    {
        ArgumentNullException.ThrowIfNull(items);
        return new(true, items, new Pagination(page, pageSize, totalItems), message, null, null);
    }

    public static ApiResponse<T> Fail(string message, object? errors = null, string? traceId = null) =>
        new(false, default, new Pagination(1, 1, 0), message, errors, traceId);
}
