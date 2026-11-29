using Microsoft.AspNetCore.Diagnostics.HealthChecks;

namespace ToDo.Api.Health;

public static class HealthEndpoints
{
    public const string LivePath = "/health/live";
    public const string ReadyPath = "/health/ready";
    public const string ReadyTag = "ready";

    public static IEndpointRouteBuilder MapHealthEndpoints(this IEndpointRouteBuilder endpoints)
    {
        // Liveness runs no dependency checks: a failing dependency must not make
        // Kubernetes restart an otherwise healthy process.
        endpoints.MapHealthChecks(LivePath, new HealthCheckOptions { Predicate = _ => false });

        // Readiness runs the checks tagged "ready", so register dependency checks with ReadyTag.
        endpoints.MapHealthChecks(ReadyPath, new HealthCheckOptions
        {
            Predicate = registration => registration.Tags.Contains(ReadyTag)
        });

        return endpoints;
    }
}
