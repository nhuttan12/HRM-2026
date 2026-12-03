using BackEnd.Infrastructure;

var builder = WebApplication.CreateBuilder(args);
// Local .env is optional and is used only in Development. Standard providers override it.
if (builder.Environment.IsDevelopment())
{
    var path = Path.Combine(builder.Environment.ContentRootPath, ".env");
    if (File.Exists(path))
    {
        var values = new Dictionary<string, string?>(StringComparer.OrdinalIgnoreCase);
        foreach (var rawLine in File.ReadLines(path))
        {
            var line = rawLine.Trim();
            if (line.Length == 0 || line.StartsWith('#')) continue;
            var separator = line.IndexOf('=');
            if (separator <= 0) throw new InvalidOperationException("Invalid .env entry.");
            var key = line[..separator].Trim();
            var value = line[(separator + 1)..].Trim();
            if (value.Length >= 2 && ((value[0] == '\"' && value[^1] == '\"') || (value[0] == '\'' && value[^1] == '\'')))
                value = value[1..^1];
            key = key == "HRM_CONNECTION_STRING" ? "ConnectionStrings:Hrm" : key.Replace("__", ":");
            if (!values.TryAdd(key, value)) throw new InvalidOperationException($"Duplicate .env key: {key}");
        }
        builder.Configuration.AddInMemoryCollection(values);
        builder.Configuration.AddUserSecrets<Program>(optional: true);
        builder.Configuration.AddEnvironmentVariables();
        builder.Configuration.AddCommandLine(args);
    }
}
// Register application and feature services before building the host.
builder.Services.AddApplicationServices(builder.Configuration);

var app = builder.Build();

// Configure the HTTP pipeline and expose controller routes.
app.UseApplicationPipeline();
app.MapControllers();
app.Run();

public partial class Program { }
