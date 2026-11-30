# Multi-stage build: the .NET SDK is only inside the build stage, so the agent only
# needs Docker. The final image contains just the ASP.NET runtime and the published app.

FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src

# Restore first (cached layer as long as the project file does not change).
COPY src/HelloAca/HelloAca.csproj src/HelloAca/
RUN dotnet restore src/HelloAca/HelloAca.csproj

COPY src/ src/
RUN dotnet publish src/HelloAca/HelloAca.csproj -c Release -o /app/publish --no-restore /p:UseAppHost=false

FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS final
WORKDIR /app

# The pipeline passes the build ID; the app shows it so you can see which image is live.
ARG APP_VERSION=local
ENV APP_VERSION=${APP_VERSION} \
    ASPNETCORE_HTTP_PORTS=80

# Port 80 matches the Container App ingress target_port in Terraform.
EXPOSE 80

COPY --from=build /app/publish .
ENTRYPOINT ["dotnet", "HelloAca.dll"]
