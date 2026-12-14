# Prepara Google Drive: lo instala si falta (winget), espera el inicio de sesion y crea la carpeta.
. "$PSScriptRoot\lib.ps1"
$cfg = Get-Cfg
if (-not $cfg.drive.enabled) { Write-Host 'Drive desactivado en config.json (drive.enabled)'; exit 0 }

$root = Find-DriveRoot
if (-not $root) {
    $exe = @("$env:ProgramFiles\Google\Drive File Stream\*\GoogleDriveFS.exe") | Where-Object { Test-Path $_ }
    if (-not $exe) {
        Write-Host 'Instalando Google Drive para escritorio (winget)...' -ForegroundColor Cyan
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            Write-Host 'No hay winget. Instala Drive desde https://www.google.com/drive/download/ y repite.' -ForegroundColor Yellow; exit 1 }
        winget install -e --id Google.GoogleDrive --accept-package-agreements --accept-source-agreements
    }
    $e = Get-ChildItem "$env:ProgramFiles\Google\Drive File Stream" -Recurse -Filter GoogleDriveFS.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($e) { Start-Process $e.FullName }
    Write-Host 'Inicia sesion en Google Drive (ventana nueva). Esperando hasta 5 min...' -ForegroundColor Yellow
    for ($i = 0; $i -lt 60 -and -not $root; $i++) { Start-Sleep 5; $root = Find-DriveRoot }
    if (-not $root) { Write-Host 'No detecte Drive. Se continua en modo local.' -ForegroundColor Red; exit 1 }
}
$path = Join-Path $root $cfg.drive.folderName
New-Item -ItemType Directory -Force $path | Out-Null
Write-Host "Drive OK: $path" -ForegroundColor Green
