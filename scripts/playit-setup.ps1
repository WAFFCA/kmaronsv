# Playit.gg (agente clasico v0.15.26, standalone): descarga y vincula a tu cuenta una sola vez.
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
$root = Split-Path $PSScriptRoot -Parent; $rt = "$root\runtime"
$cfg = Get-Content "$root\config.json" -Raw | ConvertFrom-Json
if (-not $cfg.playit.enabled) { Write-Host 'Playit desactivado (modo local/desarrollo).'; exit 0 }
New-Item -ItemType Directory -Force $rt | Out-Null
$exe = "$rt\playit.exe"
if (-not (Test-Path $exe)) {
    Write-Host 'Descargando Playit...' -ForegroundColor Cyan
    Invoke-WebRequest 'https://github.com/playit-cloud/playit-agent/releases/download/v0.15.26/playit-windows-x86_64-signed.exe' -OutFile $exe
}
$secret = "$rt\playit.secret"
if (-not (Test-Path $secret)) {
    # Sin clave, el agente imprime un enlace de vinculacion y escribe la clave al aprobarlo.
    $log = "$rt\playit-claim.log"; Remove-Item $log -ErrorAction SilentlyContinue
    $p = Start-Process $exe -ArgumentList '--secret_path',"`"$secret`"",'--stdout','start' -RedirectStandardOutput $log -RedirectStandardError "$rt\playit-claim.err" -PassThru -WindowStyle Hidden
    $opened = $false
    for ($i = 0; $i -lt 100 -and -not (Test-Path $secret); $i++) {
        Start-Sleep 3
        if (-not $opened -and (Test-Path $log)) {
            $m = Select-String $log -Pattern 'https://playit.gg/claim/\w+' | Select-Object -First 1
            if ($m) { $u = $m.Matches[0].Value; Write-Host "Aprueba el agente en: $u" -ForegroundColor Yellow; Start-Process $u; $opened = $true }
        }
    }
    Start-Sleep 2; if (-not $p.HasExited) { Stop-Process $p -Force }
    if (-not (Test-Path $secret)) { Write-Host 'No se completo la vinculacion. Repite setup.bat.' -ForegroundColor Red; exit 1 }
    Write-Host 'Playit vinculado.' -ForegroundColor Green
}
