using System;
using ToDo.Application.Services;
using ToDo.Infrastructure;

var builder = WebApplication.CreateBuilder(args);

// Configure CORS from configuration (supports dev & production)
var allowedOrigins = builder.Configuration.GetSection("Cors:AllowedOrigins").Get<string[]>();
builder.Services.AddCors(options =>
{
    options.AddPolicy("DefaultCors", policy =>
    {
        if (builder.Environment.IsDevelopment())
        {
            // Allow any loopback (localhost) origin during development so the SPA can run on varying ports.
            policy.SetIsOriginAllowed(origin =>
            {
                try
                {
                    var uri = new Uri(origin);
                    return uri.IsLoopback;
                }
                catch
                {
                    return false;
                }
            })
            .AllowAnyHeader()
            .AllowAnyMethod()
            .AllowCredentials();
        }
        else
        {
            if (allowedOrigins == null || allowedOrigins.Length == 0)
            {
                throw new InvalidOperationException("CORS AllowedOrigins not configured. Set Cors:AllowedOrigins in configuration (e.g., appsettings.json) to explicitly list allowed origins.");
            }
            policy.WithOrigins(allowedOrigins)
                  .AllowAnyHeader()
                  .AllowAnyMethod()
                  .AllowCredentials();
        }
    });
});

// Add services to the container.
builder.Services.AddControllers();
// Learn more about configuring OpenAPI at https://aka.ms/aspnet/openapi
builder.Services.AddOpenApi();

// Register infrastructure
builder.Services.AddInfrastructureServices(builder.Configuration);

// Register application services
builder.Services.AddScoped<IToDoService, ToDoService>();

var app = builder.Build();

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment()) app.MapOpenApi();

app.UseHttpsRedirection();

// Apply CORS policy globally
app.UseCors("DefaultCors");

app.MapControllers();

await app.RunAsync();