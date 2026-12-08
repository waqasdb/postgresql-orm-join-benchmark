$ErrorActionPreference = "Stop"

docker compose up -d
Write-Host "Waiting for PostgreSQL to become ready..."
do {
    Start-Sleep -Seconds 2
    docker exec pg17-orm-lab pg_isready -U postgres -d orm_lab *> $null
    $ready = ($LASTEXITCODE -eq 0)
} until ($ready)

Write-Host "PostgreSQL 17 is ready."
docker exec pg17-orm-lab psql -U postgres -d orm_lab -c "SELECT version(); SHOW work_mem;"
