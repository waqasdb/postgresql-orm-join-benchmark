$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path ".\results" | Out-Null

Get-Content ".\sql\03_optimized_indexes.sql" -Raw |
    docker exec -i pg17-orm-lab psql -U postgres -d orm_lab -X -P pager=off
if ($LASTEXITCODE -ne 0) { throw "Index creation failed." }

Get-Content ".\sql\04_optimized_split_queries.sql" -Raw |
    docker exec -i pg17-orm-lab psql -U postgres -d orm_lab -X -P pager=off |
    Tee-Object -FilePath ".\results\optimized-plans.txt"

if ($LASTEXITCODE -ne 0) { throw "Optimized query execution failed." }
