# Sincronizacion con Google Drive. Uso: drive-sync.ps1 pull|push
param([Parameter(Mandatory)][ValidateSet('pull','push')]$Mode)
. "$PSScriptRoot\lib.ps1"
$cfg = Get-Cfg
if (-not $cfg.drive.enabled) { exit 0 }
$remote = Get-DriveServerPath $cfg
if (-not $remote) { Write-Host 'Google Drive no detectado. Ejecuta setup.bat o pon drive.enabled=false.' -ForegroundColor Red; exit 1 }
$local = Join-Path (Split-Path $PSScriptRoot -Parent) 'server'
$lock = "$remote\server.lock"; $me = $env:COMPUTERNAME
New-Item -ItemType Directory -Force $remote, $local | Out-Null
$exDirs = @('logs','cache','libraries','versions','.paper-remapped')
$exFiles = @('paper.jar','*.log','session.lock','server.lock')

if ($Mode -eq 'pull') {
    if (Test-Path $lock) {
        $l = (Get-Content $lock -Raw).Trim()
        if ($l -notlike "$me*") { Write-Host "El servidor esta en uso por: $l`nSi es un error, borra $lock" -ForegroundColor Red; exit 2 }
    }
    "$me $(Get-Date -Format s)" | Set-Content $lock
    Write-Host 'Bajando mundo desde Drive...' -ForegroundColor Cyan
    robocopy $remote $local /E /XO /R:2 /W:2 /NFL /NDL /NJH /NP /XF $exFiles | Out-Null
} else {
    Write-Host 'Subiendo mundo a Drive...' -ForegroundColor Cyan
    robocopy $local $remote /E /XO /R:2 /W:2 /NFL /NDL /NJH /NP /XD $exDirs /XF $exFiles | Out-Null
}
if ($LASTEXITCODE -ge 8) { Write-Host 'Error copiando (lock NO liberado)' -ForegroundColor Red; exit 1 }
if ($Mode -eq 'push') { Remove-Item $lock -Force -ErrorAction SilentlyContinue }
exit 0
