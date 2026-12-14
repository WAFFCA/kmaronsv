# Funciones compartidas. Uso: . "$PSScriptRoot\lib.ps1"
function Get-Cfg { Get-Content (Join-Path (Split-Path $PSScriptRoot -Parent) 'config.json') -Raw | ConvertFrom-Json }

# Busca la carpeta raiz de Google Drive ("Mi unidad", "My Drive", ...) en cualquier unidad.
function Find-DriveRoot {
    $names = 'Mi unidad','My Drive','Meu Drive','Mon Drive','Mein Laufwerk','Il mio Drive'
    foreach ($d in (Get-PSDrive -PSProvider FileSystem)) {
        foreach ($n in $names) {
            $p = Join-Path $d.Root $n
            if (Test-Path -LiteralPath $p) { return $p }
        }
    }
    return $null
}

# Devuelve la carpeta del servidor en Drive (null si Drive esta desactivado o no disponible).
function Get-DriveServerPath($cfg) {
    if (-not $cfg.drive.enabled) { return $null }
    if ($cfg.drive.pathOverride) { return $cfg.drive.pathOverride }
    $r = Find-DriveRoot
    if (-not $r) { return $null }
    return Join-Path $r $cfg.drive.folderName
}
