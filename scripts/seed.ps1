$ErrorActionPreference = "Stop"
Get-Content ".\sql\00_setup_and_seed.sql" -Raw |
    docker exec -i pg17-orm-lab psql -U postgres -d orm_lab -X -v ON_ERROR_STOP=1
if ($LASTEXITCODE -ne 0) { throw "Seed script failed." }
