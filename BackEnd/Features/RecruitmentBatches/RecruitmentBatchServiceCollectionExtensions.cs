namespace BackEnd.Features.RecruitmentBatches;

public static class RecruitmentBatchServiceCollectionExtensions
{
    public static IServiceCollection AddRecruitmentBatchFeature(this IServiceCollection services)
    {
        services.AddScoped<CreateRecruitmentBatchService>();
        return services;
    }
}
