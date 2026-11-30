using BackEnd.Features.Auth;
using BackEnd.Common.Responses;

namespace BackEnd.Infrastructure;

public static class ApplicationPipelineExtensions
{
    public static WebApplication UseApplicationPipeline(this WebApplication app)
    {
        // Handle errors globally and expose OpenAPI only in development.
        app.UseExceptionHandler();
        if (app.Environment.IsDevelopment())
        {
            app.MapOpenApi();
            app.UseSwaggerUI(options => options.SwaggerEndpoint("/openapi/v1.json", "HRM API v1"));
        }

        // Keep authentication before authorization and CSRF validation in the request pipeline.
        app.UseHttpsRedirection();
        app.UseCors("Frontend");
        app.UseStatusCodePages(async context =>
        {
            var response = context.HttpContext.Response;
            var message = response.StatusCode switch
            {
                StatusCodes.Status400BadRequest => "Bad request.",
                StatusCodes.Status401Unauthorized => "Authentication is required or credentials are invalid.",
                StatusCodes.Status403Forbidden => "Access denied.",
                StatusCodes.Status404NotFound => "Resource not found.",
                StatusCodes.Status405MethodNotAllowed => "Method not allowed.",
                _ => "The request could not be completed."
            };
            await response.WriteAsJsonAsync(ApiResponse<object>.Fail(message,
                traceId: context.HttpContext.TraceIdentifier));
        });
        app.UseAuthentication();
        app.UseAuthorization();
        app.UseMiddleware<AntiforgeryValidationMiddleware>();

        return app;
    }
}
