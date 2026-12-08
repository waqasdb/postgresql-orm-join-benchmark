$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path ".\results" | Out-Null

Get-Content ".\sql\01_baseline_join.sql" -Raw |
    docker exec -i pg17-orm-lab psql -U postgres -d orm_lab -X -P pager=off |
    Tee-Object -FilePath ".\results\baseline-plan.txt"

if ($LASTEXITCODE -ne 0) { throw "Baseline plan execution failed." }
