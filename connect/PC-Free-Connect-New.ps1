# PC-Free launcher for the NEW Windows Codespace (West Europe).
# Keep this file beside PC-Free-Connect-New.cmd.
$ErrorActionPreference = "Stop"
$Codespace = "cautious-palm-tree-xr4x64x5rpgpcpjgp"
$WebPort = 18006
$RdpPort = 13389
$Repo = "HadiJa2/PC-Free"
$LogDir = Join-Path $env:LOCALAPPDATA "PC-Free"

function Fail([string]$Message) {
    Write-Host "PC-Free: $Message" -ForegroundColor Red
    Read-Host "Press Enter to close"
    exit 1
}
function Test-Port([int]$Port) {
    $client = [System.Net.Sockets.TcpClient]::new()
    try {
        $task = $client.BeginConnect("127.0.0.1", $Port, $null, $null)
        if (-not $task.AsyncWaitHandle.WaitOne(1200)) { return $false }
        $client.EndConnect($task)
        return $true
    } catch { return $false } finally { $client.Dispose() }
}
function Start-Tunnel([int]$RemotePort, [int]$LocalPort, [string]$Name) {
    if (Test-Port $LocalPort) {
        $listener = Get-NetTCPConnection -LocalPort $LocalPort -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($listener) {
            $owner = Get-CimInstance Win32_Process -Filter "ProcessId = $($listener.OwningProcess)" -ErrorAction SilentlyContinue
            $expected = "codespace ports forward $($RemotePort):$LocalPort"
            if ($owner -and $owner.Name -eq "gh.exe" -and $owner.CommandLine -and
                $owner.CommandLine.Contains($Codespace) -and $owner.CommandLine.Contains($expected)) {
                Write-Host "$Name tunnel for the selected Codespace is already running." -ForegroundColor DarkGray
                return
            }
        }
        Fail "Local port $LocalPort is already occupied by an unrelated process. Close it and retry."
    }
    $gh = (Get-Command gh -ErrorAction Stop).Source
    $out = Join-Path $LogDir "$Name-tunnel.log"
    $err = Join-Path $LogDir "$Name-tunnel-error.log"
    $p = Start-Process -FilePath $gh -ArgumentList @("codespace","ports","forward","$($RemotePort):$LocalPort","-c",$Codespace) -WindowStyle Hidden -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
    for ($i=0; $i -lt 60; $i++) {
        if (Test-Port $LocalPort) { return }
        if ($p.HasExited) { break }
        Start-Sleep -Seconds 1
    }
    Fail "$Name tunnel failed. See $out and $err"
}

Write-Host "PC-Free - NEW Windows (West Europe)" -ForegroundColor Cyan
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { Fail "GitHub CLI (gh) is not installed." }
if (-not (Get-Command mstsc.exe -ErrorAction SilentlyContinue)) { Fail "mstsc.exe was not found." }
& gh auth status *> $null
if ($LASTEXITCODE -ne 0) { Fail "GitHub CLI is not authenticated. Run gh auth login and gh auth refresh -s codespace." }
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

Write-Host "[1/4] Checking the NEW Codespace..." -ForegroundColor Cyan
$state = & gh api "user/codespaces/$Codespace" --jq .state 2>$null
if ($LASTEXITCODE -ne 0) { Fail "Cannot find/access Codespace $Codespace." }
$state = "$state".Trim()
if ($state -ne "Available") {
    if ($state -eq "ShuttingDown") {
        Write-Host "Waiting for Codespace shutdown to finish..." -ForegroundColor Yellow
        for ($i=0; $i -lt 60; $i++) {
            Start-Sleep -Seconds 5
            $state = (& gh api "user/codespaces/$Codespace" --jq .state 2>$null)
            if ("$state".Trim() -ne "ShuttingDown") { break }
        }
    }
    if ("$state".Trim() -eq "Shutdown") {
        & gh api -X POST "user/codespaces/$Codespace/start" *> $null
        if ($LASTEXITCODE -ne 0) {
            $state = (& gh api "user/codespaces/$Codespace" --jq .state 2>$null)
            if ("$state".Trim() -notin @("Available","Starting","Queued","Provisioning")) {
                Fail "GitHub could not start the new Codespace."
            }
        }
    } elseif ("$state".Trim() -notin @("Available","Starting","Queued","Provisioning","Starting")) {
        Fail "Unexpected Codespace state: $state"
    }
}
$ready = $false
for ($i=0; $i -lt 180; $i++) {
    $state = & gh api "user/codespaces/$Codespace" --jq .state 2>$null
    if ($LASTEXITCODE -eq 0 -and "$state".Trim() -eq "Available") { $ready=$true; break }
    Start-Sleep -Seconds 5
}
if (-not $ready) { Fail "Codespace did not become Available within 15 minutes." }

Write-Host "[2/4] Starting Windows from windows-new-data/data.qcow2..." -ForegroundColor Cyan
& gh codespace ssh -c $Codespace -- bash /workspaces/PC-Free/scripts/start-windows-new.sh
if ($LASTEXITCODE -ne 0) { Fail "New Windows startup failed. No disk deletion or reinstallation was attempted." }

Write-Host "[3/4] Opening the Web Viewer..." -ForegroundColor Cyan
Start-Tunnel -RemotePort $WebPort -LocalPort $WebPort -Name "new-web"
$webReady = $false
for ($i=0; $i -lt 60; $i++) {
    try {
        $r = Invoke-WebRequest -Uri "http://127.0.0.1:$WebPort/" -UseBasicParsing -TimeoutSec 4
        if ($r.StatusCode -ge 200 -and $r.StatusCode -lt 400) { $webReady=$true; break }
    } catch {}
    Start-Sleep -Seconds 2
}
if (-not $webReady) { Fail "Web Viewer did not respond at http://127.0.0.1:$WebPort/." }
Start-Process "http://127.0.0.1:$WebPort/"

Write-Host "[4/4] Opening RDP..." -ForegroundColor Cyan
Start-Tunnel -RemotePort $RdpPort -LocalPort $RdpPort -Name "new-rdp"
Start-Process -FilePath "mstsc.exe" -ArgumentList "/v:127.0.0.1:$RdpPort"
Write-Host "Connected to the NEW Windows Codespace. Keep this launcher/tunnel processes running." -ForegroundColor Green
Write-Host "If the desktop is not ready yet, wait in the Web Viewer before accepting the RDP session."
Read-Host "Press Enter to close this launcher window"
