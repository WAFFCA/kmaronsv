# Arranca Paper con consola a colores (mismo estilo que el bot) y muestra las IPs al final del arranque.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib.ps1"
$root = Split-Path $PSScriptRoot -Parent
$cfg  = Get-Cfg
$java = (Get-Content "$root\runtime\java_path.txt" -Raw).Trim()
$ram  = $cfg.ramGB
[Console]::OutputEncoding = [Text.Encoding]::UTF8

# --- ANSI en consola Windows ---
Add-Type -Namespace K -Name Con -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetStdHandle(int h);
[DllImport("kernel32.dll")] public static extern bool GetConsoleMode(IntPtr h, out int m);
[DllImport("kernel32.dll")] public static extern bool SetConsoleMode(IntPtr h, int m);
'@
$h = [K.Con]::GetStdHandle(-11); $m = 0
if ([K.Con]::GetConsoleMode($h, [ref]$m)) { [void][K.Con]::SetConsoleMode($h, $m -bor 4) }

$e = [char]27
$R = "$e[0m"; $DIM = "$e[2m$e[90m"; $CY = "$e[1m$e[36m"; $YE = "$e[1m$e[33m"
$RE = "$e[1m$e[31m"; $MA = "$e[1m$e[35m"; $GR = "$e[1m$e[32m"; $WH = "$e[1m$e[97m"

function Write-Line($level, $color, $msg) {
    $ts = Get-Date -Format 'HH:mm:ss'
    $msg = [regex]::Replace($msg, '\[([A-Za-z][\w.\- ]*)\]', { param($m) "$MA[$($m.Groups[1].Value)]$R" })
    Write-Host "$DIM[$ts]$R $color[$level]$R $msg"
}

# --- Direcciones publicas ---
function Get-Addresses {
    $a = [ordered]@{ Java = "localhost:$($cfg.port)"; Bedrock = "localhost:$($cfg.bedrockPort)"; Mode = 'LOCAL' }
    $exe = "$root\runtime\playit.exe"; $sec = "$root\runtime\playit.secret"
    if ($cfg.playit.enabled -and (Test-Path $exe) -and (Test-Path $sec)) {
        try {
            $j = (& $exe --secret_path $sec tunnels list 2>$null | Out-String) | ConvertFrom-Json
            foreach ($t in $j.tunnels) {
                $d = $t.alloc.data; if (-not $d) { continue }
                $lp = $t.origin.data.local_port
                $host_ = if ($d.assigned_domain) { $d.assigned_domain } else { $d.ip_hostname }
                if ($lp -eq $cfg.port)        { $a.Java    = if ($d.assigned_srv) { $host_ } else { "$($host_):$($d.port_start)" } }
                if ($lp -eq $cfg.bedrockPort) { $a.Bedrock = "$($host_):$($d.port_start)" }
                $a.Mode = 'PLAYIT'
            }
        } catch { }
    }
    return $a
}
function Show-Banner {
    $a = Get-Addresses
    $line = "$CY" + ('=' * 52) + $R
    Write-Host ""
    Write-Host $line
    Write-Host "  $WH SERVIDOR LISTO $R $DIM($($a.Mode))$R"
    Write-Host "  $GR JAVA    $R $WH$($a.Java)$R"
    Write-Host "  $GR BEDROCK $R $WH$($a.Bedrock)$R   $DIM(UDP)$R"
    Write-Host $line
    Write-Host "  $DIM escribe 'ip' para ver esto otra vez, 'stop' para apagar$R"
    Write-Host ""
}

# --- Colorear cada linea del servidor ---
function Format-ServerLine($raw) {
    $line = [regex]::Replace($raw, "$([char]27)\[[0-9;?]*[A-Za-z]", '').Replace([string][char]0xFEFF,'').TrimEnd()
    while ($line.StartsWith('> ')) { $line = $line.Substring(2) }
    if (-not $line -or $line -eq '>') { return }
    if ($line -match '^\[\d\d:\d\d:\d\d (INFO|WARN|ERROR)\]: ?(.*)$') {
        $lvl = $Matches[1]; $msg = $Matches[2]
        switch ($lvl) {
            'WARN'  { $abbr = 'WARN'; $col = $YE }
            'ERROR' { $abbr = 'ERR '; $col = $RE }
            default { $abbr = 'INFO'; $col = $CY }
        }
        if ($msg -match 'Done \(') { Write-Line $abbr $GR "$GR$msg$R"; return $true }
        if ($msg -match 'issued server command|^\[Not Secure\]|^<') { Write-Line 'CMD ' $MA $msg; return }
        if ($msg -match 'joined the game|logged in with entity') { Write-Line 'JOIN' $GR "$GR$msg$R"; return }
        if ($msg -match 'left the game|lost connection') { Write-Line 'LEAV' $YE "$YE$msg$R"; return }
        if ($lvl -eq 'ERROR') { Write-Line $abbr $col "$RE$msg$R"; return }
        if ($lvl -eq 'WARN')  { Write-Line $abbr $col "$YE$msg$R"; return }
        Write-Line $abbr $col $msg
    }
    elseif ($line -match '^\s+at |^Caused by|Exception') { Write-Host "$DIM$line$R" }
    else { Write-Host $line }
}

# --- Lanzar Paper ---
$flags = "-Xms${ram}G -Xmx${ram}G -XX:+UseG1GC -XX:+ParallelRefProcEnabled -XX:MaxGCPauseMillis=200 -XX:+UnlockExperimentalVMOptions -XX:+DisableExplicitGC -XX:+AlwaysPreTouch -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 -XX:G1HeapRegionSize=8M -XX:G1ReservePercent=20 -XX:InitiatingHeapOccupancyPercent=15 -Dusing.aikars.flags=https://mcflags.emc.gs -Dfile.encoding=UTF-8 -jar paper.jar --nogui"
$psi = New-Object Diagnostics.ProcessStartInfo
$psi.FileName = $java; $psi.Arguments = $flags; $psi.WorkingDirectory = "$root\server"
$psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.RedirectStandardInput = $true
$psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
$psi.StandardOutputEncoding = [Text.Encoding]::UTF8
Write-Line 'INFO' $CY "[KMARONSV] Iniciando Paper con ${ram}G de RAM..."
$p = [Diagnostics.Process]::Start($psi)
$stdin = New-Object IO.StreamWriter($p.StandardInput.BaseStream, (New-Object Text.UTF8Encoding($false))); $stdin.AutoFlush = $true

$outT = $p.StandardOutput.ReadLineAsync(); $errT = $p.StandardError.ReadLineAsync()
$q = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
$rs = [runspacefactory]::CreateRunspace(); $rs.Open(); $rs.SessionStateProxy.SetVariable('q', $q)
$ps = [powershell]::Create(); $ps.Runspace = $rs
[void]$ps.AddScript({ while ($true) { $l = [Console]::In.ReadLine(); if ($null -eq $l) { break }; $q.Enqueue($l) } }).BeginInvoke()
$doneAt = $null; $bannerShown = $false

while ($true) {
    $busy = $false
    if ($outT.IsCompleted) {
        $busy = $true
        if ($null -eq $outT.Result) { if ($p.HasExited) { break } } else {
            $r = Format-ServerLine $outT.Result
            if ($r -eq $true) { $doneAt = Get-Date }
            if ($outT.Result -match 'Started Geyser|Geyser.*Started' -and $doneAt -and -not $bannerShown) { $bannerShown = $true; Show-Banner }
            $outT = $p.StandardOutput.ReadLineAsync()
        }
    }
    if ($errT.IsCompleted) {
        $busy = $true
        if ($null -ne $errT.Result) { Write-Host "$DIM$($errT.Result)$R"; $errT = $p.StandardError.ReadLineAsync() }
        else { $errT = [Threading.Tasks.Task]::Delay(-1).ContinueWith({ $null }) }
    }
    $cmd = $null
    while ($q.TryDequeue([ref]$cmd)) {
        $busy = $true
        $cmd = $cmd.Trim()
        if ($cmd -eq 'ip') { Show-Banner }
        elseif ($cmd) { Write-Line 'CMD ' $MA "$GR> $cmd$R"; if (-not $p.HasExited) { $stdin.WriteLine($cmd) } }
    }
    # Si Geyser no avisa, mostrar el banner igualmente 8 s despues de "Done"
    if ($doneAt -and -not $bannerShown -and ((Get-Date) - $doneAt).TotalSeconds -gt 8) { $bannerShown = $true; Show-Banner }
    if ($p.HasExited -and -not $outT.IsCompleted -and -not $busy) { Start-Sleep -Milliseconds 100; if ($p.HasExited -and -not $outT.IsCompleted) { break } }
    if (-not $busy) { Start-Sleep -Milliseconds 20 }
}
Write-Line 'INFO' $YE "[KMARONSV] Servidor detenido (codigo $($p.ExitCode))."
exit 0


