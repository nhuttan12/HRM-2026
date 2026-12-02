using BackEnd.Common.Data;
using BackEnd.Common.Exceptions;
using BackEnd.Common.Responses;
using BackEnd.Features.Auth;
using BackEnd.Features.RecruitmentBatches;
using BackEnd.Features.Candidates;
using BackEnd.Features.Permissions;
using BackEnd.Features.RecruitmentTracking;
using Microsoft.AspNetCore.Mvc;

namespace BackEnd.Infrastructure;

public static class ApplicationServiceCollectionExtensions
{
    public static IServiceCollection AddApplicationServices(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        // Register shared framework, database, and feature-specific services.
        services.AddOpenApi();
        services.AddProblemDetails();
        services.AddExceptionHandler<GlobalExceptionHandler>();
        services.AddControllers().ConfigureApiBehaviorOptions(options =>
        {
            options.SuppressMapClientErrors = true;
            options.InvalidModelStateResponseFactory = context =>
            {
                var errors = context.ModelState
                    .Where(entry => entry.Value?.Errors.Count > 0)
                    .ToDictionary(entry => entry.Key, entry => entry.Value!.Errors
                        .Select(error => string.IsNullOrEmpty(error.ErrorMessage) ? "Invalid value." : error.ErrorMessage)
                        .ToArray());
                return new BadRequestObjectResult(ApiResponse<object>.Fail("Validation failed.", errors,
                    context.HttpContext.TraceIdentifier));
            };
        });
        services.AddDataAccess();
        services.AddAuthFeature(configuration);
        services.AddRecruitmentBatchFeature();
        services.AddScoped<SearchCandidatesService>();
        services.AddScoped<GetCandidateService>();
        services.AddScoped<CreateCandidateService>();
        services.AddScoped<UpdateCandidateService>();
        services.AddScoped<DeleteCandidateService>();
        services.AddScoped<PermissionService>();
        services.AddScoped<RecruitmentTrackingService>();
        services.AddScoped<NegotiationService>();

        // Allow credentialed browser requests only from explicitly configured origins.
        var origins = configuration.GetSection("Cors:AllowedOrigins").Get<string[]>() ?? [];
        services.AddCors(options => options.AddPolicy("Frontend", policy =>
        {
            if (origins.Length > 0)
            {
                policy.WithOrigins(origins).AllowAnyHeader().AllowAnyMethod().AllowCredentials();
            }
        }));

        return services;
    }
}
