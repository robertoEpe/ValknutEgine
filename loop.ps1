# Ejecuta iteraciones del agente maestro hasta terminar, bloquearse o llegar al máximo.
# Uso: .\loop.ps1 -Max 30
param([int]$Max = 30)

$LogDir = "logs"
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

function Get-Estado {
    $line = Select-String -Path PROGRESS.md -Pattern '^ESTADO:' | Select-Object -First 1
    return ($line.Line -split '\s+')[1]
}

for ($i = 1; $i -le $Max; $i++) {
    $e = Get-Estado
    if ($e -eq 'COMPLETADO' -or $e -eq 'BLOQUEADO') {
        Write-Host ">> ESTADO: $e. Fin del loop. Revisa PROGRESS.md."
        exit 0
    }

    $ts = Get-Date -Format 'yyyyMMdd-HHmmss'
    Write-Host ">> Iteración $i/$Max ($ts)"

    $prompt = Get-Content -Raw PROMPT_MAESTRO.md
    claude -p $prompt --max-turns 200 --output-format text 2>&1 |
        Tee-Object -FilePath "$LogDir/iter-$ts.log"

    if (git status --porcelain) {
        git add -A
        git commit -q -m "wip: iteración $i sin commit del maestro ($ts)"
    }

    Start-Sleep -Seconds 5
}

Write-Host ">> Se alcanzó el máximo de $Max iteraciones."
