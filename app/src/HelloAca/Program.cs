// Minimal sample used to prove the flow: build image -> push to ACR -> Container App pulls it.
// Replace with the real application once the pipelines work end to end.
var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();

var version = Environment.GetEnvironmentVariable("APP_VERSION") ?? "local";

app.MapGet("/", () => Results.Ok(new
{
    message = "Hello from Azure Container Apps",
    version,                                   // image tag = Azure DevOps build ID
    revision = Environment.GetEnvironmentVariable("CONTAINER_APP_REVISION") ?? "n/a",
    host = Environment.MachineName,
    utc = DateTime.UtcNow,
}));

// Used by the pipeline's smoke test (and later by health probes).
app.MapGet("/health", () => Results.Ok(new { status = "healthy", version }));

app.Run();
