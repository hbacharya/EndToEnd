# Base images are pinned by digest so the same source always builds on the same base.
FROM mcr.microsoft.com/dotnet/sdk:10.0-noble@sha256:8c6edfb26c85153f236d26efebd9ad349aec403583f343f201ee67838b23658d AS build
WORKDIR /source

# Restore from the project files alone, so this layer stays cached until dependencies change.
COPY src/ToDo.Api/ToDo.Api.csproj src/ToDo.Api/
COPY src/ToDo.Application/ToDo.Application.csproj src/ToDo.Application/
COPY src/ToDo.Domain/ToDo.Domain.csproj src/ToDo.Domain/
COPY src/ToDo.Infrastructure/ToDo.Infrastructure.csproj src/ToDo.Infrastructure/
RUN dotnet restore src/ToDo.Api/ToDo.Api.csproj

COPY src/ src/
RUN dotnet publish src/ToDo.Api/ToDo.Api.csproj \
    --configuration Release \
    --no-restore \
    --output /app/publish \
    -p:UseAppHost=false

# Chiseled runtime: no shell or package manager, and a non-root user.
FROM mcr.microsoft.com/dotnet/aspnet:10.0-noble-chiseled@sha256:bcdfe6b8e923ad3d05f01dfa805ab97c99d742823ce030856002a6db38122712 AS runtime
WORKDIR /app
COPY --from=build /app/publish .
# Numeric UID, which Kubernetes needs in order to verify runAsNonRoot.
USER $APP_UID
EXPOSE 8080
ENTRYPOINT ["dotnet", "ToDo.Api.dll"]
