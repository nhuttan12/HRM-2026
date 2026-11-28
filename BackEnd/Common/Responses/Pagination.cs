namespace BackEnd.Common.Responses;

public sealed record Pagination
{
    public int Page { get; }
    public int PageSize { get; }
    public long TotalItems { get; }
    public long TotalPages { get; }

    public Pagination(int page, int pageSize, long totalItems)
    {
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(page);
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(pageSize);
        ArgumentOutOfRangeException.ThrowIfNegative(totalItems);

        Page = page;
        PageSize = pageSize;
        TotalItems = totalItems;
        TotalPages = totalItems / pageSize + (totalItems % pageSize == 0 ? 0 : 1);
    }
}
