@echo off
setlocal
cd /d "%~dp0"
title Servidor Minecraft (Paper + Geyser)
if not exist runtime\java_path.txt (
  echo Primero ejecuta setup.bat
  pause & exit /b 1
)
set /p JAVA=<runtime\java_path.txt
for /f %%R in ('powershell -NoProfile -Command "(Get-Content config.json -Raw | ConvertFrom-Json).ramGB"') do set RAM=%%R
for /f %%P in ('powershell -NoProfile -Command "(Get-Content config.json -Raw | ConvertFrom-Json).playit.enabled"') do set PLAYIT=%%P

powershell -NoProfile -ExecutionPolicy Bypass -File scripts\drive-sync.ps1 pull
if errorlevel 1 ( pause & exit /b 1 )

if /i "%PLAYIT%"=="True" if exist runtime\playit.secret (
  start "playit-kmaronsv" /min runtime\playit.exe --secret_path runtime\playit.secret --stdout start
)

cd server
"%JAVA%" -Xms%RAM%G -Xmx%RAM%G -XX:+UseG1GC -XX:+ParallelRefProcEnabled -XX:MaxGCPauseMillis=200 -XX:+UnlockExperimentalVMOptions -XX:+DisableExplicitGC -XX:+AlwaysPreTouch -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 -XX:G1HeapRegionSize=8M -XX:G1ReservePercent=20 -XX:InitiatingHeapOccupancyPercent=15 -Dusing.aikars.flags=https://mcflags.emc.gs -jar paper.jar --nogui
cd ..

taskkill /fi "WINDOWTITLE eq playit-kmaronsv*" /f >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\drive-sync.ps1 push
echo Servidor detenido.
pause

