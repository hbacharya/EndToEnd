using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using ToDo.Application.Repositories;
using ToDo.Infrastructure.Repositories;

namespace ToDo.Infrastructure
{
    public static class DependencyInjection
    {
        public static IServiceCollection AddInfrastructureServices(this IServiceCollection services, IConfiguration configuration)
        {
            // Register infrastructure implementations (repositories, DB contexts, external clients)
            services.AddScoped<IToDoRepository, ToDoRepository>();

            return services;
        }
    }
}
