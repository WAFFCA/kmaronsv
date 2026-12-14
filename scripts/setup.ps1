# Instala todo: Java portable, Paper, Geyser y Floodgate. Se puede ejecutar varias veces (actualiza).
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'
$root = Split-Path $PSScriptRoot -Parent
$cfg  = Get-Content "$root\config.json" -Raw | ConvertFrom-Json
$srv  = "$root\server"; $plug = "$srv\plugins"
New-Item -ItemType Directory -Force $srv, $plug, "$root\runtime" | Out-Null
$api = 'https://fill.papermc.io/v3/projects/paper'
$ua  = @{ 'User-Agent' = 'kmaronsv-setup/1.0' }

# 1) Elegir version de Paper (la mas nueva con build STABLE, o la fijada en config.json)
$ver = $cfg.version
if ($ver -eq 'auto') {
    $all = (Invoke-RestMethod $api -Headers $ua).versions.PSObject.Properties | ForEach-Object { $_.Value }
    foreach ($v in $all) {
        if ($v -match '-(rc|pre)') { continue }
        $b = Invoke-RestMethod "$api/versions/$v/builds/latest" -Headers $ua
        if ($b.channel -eq 'STABLE') { $ver = $v; $build = $b; break }
    }
} else { $build = Invoke-RestMethod "$api/versions/$ver/builds/latest" -Headers $ua }
if (-not $build) { throw "No encontre una build de Paper para '$ver'" }
Write-Host "Paper $ver (build $($build.id), $($build.channel))" -ForegroundColor Cyan

# 2) Java necesario segun Paper (portable, no toca tu Java del sistema)
$javaMajor = [int](Invoke-RestMethod "$api/versions/$ver" -Headers $ua).version.java.version.minimum
if (-not $javaMajor) { $javaMajor = 21 }
$jdir = "$root\runtime\java$javaMajor"
if (-not (Test-Path "$jdir\bin\java.exe")) {
    Write-Host "Descargando Java $javaMajor (Temurin)..." -ForegroundColor Cyan
    $zip = "$root\runtime\java$javaMajor.zip"
    Invoke-WebRequest "https://api.adoptium.net/v3/binary/latest/$javaMajor/ga/windows/x64/jre/hotspot/normal/eclipse" -OutFile $zip -Headers $ua
    $tmp = "$root\runtime\tmp"; Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    Expand-Archive $zip $tmp -Force
    Remove-Item $jdir -Recurse -Force -ErrorAction SilentlyContinue
    Move-Item (Get-ChildItem $tmp -Directory | Select-Object -First 1).FullName $jdir
    Remove-Item $tmp, $zip -Recurse -Force
}
Set-Content "$root\runtime\java_path.txt" "$jdir\bin\java.exe" -Encoding ascii

# 3) Paper (con verificacion SHA-256)
$dl = $build.downloads.'server:default'
Invoke-WebRequest $dl.url -OutFile "$srv\paper.jar" -Headers $ua
if ((Get-FileHash "$srv\paper.jar" -Algorithm SHA256).Hash -ne $dl.checksums.sha256.ToUpper()) { throw 'SHA-256 de Paper no coincide' }
Write-Host 'Paper OK' -ForegroundColor Green

# 4) Geyser + Floodgate (para Bedrock; Floodgate deja entrar sin cuenta Java)
foreach ($p in @(@('geyser','spigot','Geyser-Spigot.jar'), @('floodgate','spigot','Floodgate-Spigot.jar'))) {
    Invoke-WebRequest "https://download.geysermc.org/v2/projects/$($p[0])/versions/latest/builds/latest/downloads/$($p[1])" -OutFile "$plug\$($p[2])" -Headers $ua
    Write-Host "$($p[0]) OK" -ForegroundColor Green
}

# 5) Configuracion basica (solo si no existe, no pisa tus cambios)
Set-Content "$srv\eula.txt" "eula=true" -Encoding ascii
if (-not (Test-Path "$srv\server.properties")) {
    @"
server-port=$($cfg.port)
motd=Servidor Paper + Geyser
online-mode=true
difficulty=normal
max-players=20
view-distance=10
simulation-distance=8
white-list=false
"@ | Set-Content "$srv\server.properties" -Encoding ascii
}
# Geyser (Bedrock) usara el puerto UDP configurado
$gdir = "$plug\Geyser-Spigot"; New-Item -ItemType Directory -Force $gdir | Out-Null
if (-not (Test-Path "$gdir\config.yml")) {
    @"
bedrock:
  port: $($cfg.bedrockPort)
  clone-remote-port: false
remote:
  address: auto
  auth-type: floodgate
"@ | Set-Content "$gdir\config.yml" -Encoding ascii
}
# 6) Google Drive (instala/detecta y crea la carpeta)
& "$PSScriptRoot\drive-setup.ps1"
# 7) Playit (tunel para jugar desde internet)
& "$PSScriptRoot\playit-setup.ps1"
Write-Host "`nListo. Ejecuta start.bat" -ForegroundColor Green


