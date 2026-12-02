namespace BackEnd.Features.RecruitmentBatches;

public static class RecruitmentBatchServiceCollectionExtensions
{
    public static IServiceCollection AddRecruitmentBatchFeature(this IServiceCollection services)
    {
        services.AddScoped<CreateRecruitmentBatchService>();
        services.AddScoped<CreateProposalService>();
        services.AddScoped<ListRecruitmentService>();
        services.AddScoped<OpenFromProposalService>();
        return services;
    }
}
