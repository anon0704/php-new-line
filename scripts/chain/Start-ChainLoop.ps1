# Runs the chain until each lane has -QueueTarget email and WhatsApp messages queued (Get-SendForecast -Lane, Queued), the lane with the least first: one fresh headless `claude -p` run of -Batch prospects
# (one by default, so each is queued and pinged before the next starts) at a time, then rests until the next -WakeHour (07:00 Singapore time by default). Stop it with Ctrl-C; the next run resumes from each prospect's status.
# The sender still sends no more than Get-DailyCap a day.
# -Runner, -Ping, -Sleep and -Clock exist for tests and default to the real thing.
[CmdletBinding()]
param(
    [int]$Batch = 1,
    [int]$QueueTarget = 135,
    [Parameter(Mandatory)][string[]]$Lanes,
    [int]$WakeHour = 7,
    [int]$StallLimit = 5,
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path,
    [string]$OwnerServices = (Join-Path (Split-Path $RepoRoot -Parent) 'owner-services'),
    [string]$StateDir = (Join-Path $RepoRoot '.local\chain-run'),
    [scriptblock]$Runner, [scriptblock]$Ping, [scriptblock]$Sleep, [scriptblock]$Clock = { Get-SgNow },
    [int]$MaxLoops = 0
)
$Lanes = @($Lanes -split ',')   # pwsh -File passes 'a,b' as one string
Import-Module (Join-Path $PSScriptRoot 'Chain.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendQueue.psm1') -Force -DisableNameChecking
New-Item -ItemType Directory -Force $StateDir | Out-Null
$ws = Get-SendSetting WORKSPACE_DIR
# One loop at a time: the sender task starts one whenever it can take this lock.
try { $lock = [IO.File]::Open((Join-Path $StateDir 'loop.lock'), 'OpenOrCreate', 'ReadWrite', 'None') }
catch [IO.IOException] { Write-Warning 'The refill loop is already running.'; return }
$outFile = Join-Path $StateDir 'headless-out.txt'; $logFile = Join-Path $StateDir 'loop-log.txt'; $pingedFile = Join-Path $StateDir 'refused-pinged.txt'

if (-not $Ping) { $Ping = { param($text) Push-Location $OwnerServices; try { python telegram_send/cli.py $text | Out-Null; $LASTEXITCODE -eq 0 } catch { $false } finally { Pop-Location } } }   # returns $false when the ping did not go
if (-not $Sleep) { $Sleep = { param($until) while ((Get-SgNow) -lt $until) { Start-Sleep -Seconds ([Math]::Min(300, [Math]::Max(1, ($until - (Get-SgNow)).TotalSeconds))) } } }
if (-not $Runner) {
    $Runner = {
        param($lane, $n)
        Set-Location $RepoRoot; git pull --ff-only origin main | Out-Null
        if ($LASTEXITCODE -ne 0) { return "git pull failed (exit $LASTEXITCODE); no run started" }   # stale engine code never runs; the loop stops and pings
        $prompt = Get-HeadlessPrompt $lane $n
        Remove-Item $outFile -ErrorAction SilentlyContinue   # a failed launch must not leave the last run's closing line behind
        $env:CLAUDE_CODE_DISABLE_BACKGROUND_TASKS = '1'   # a run once ended its turn while a background agent still worked
        & claude -p $prompt --model sonnet --effort medium --dangerously-skip-permissions --chrome *> $outFile
        "$(Get-Content $outFile -Raw -ErrorAction SilentlyContinue)"
    }
}
function Write-LoopLog([string]$Text) { Add-Content $logFile ("{0:yyyy-MM-dd HH:mm} | {1}" -f (& $Clock), $Text) }

$noProgress = 0; $bad = 0; $last = $null; $i = 0; $iter = 0; $dry = @{}
Write-LoopLog "loop start: batch $Batch, lanes $($Lanes -join ',')"
:loop while ($true) {
    if ($MaxLoops -and $iter++ -ge $MaxLoops) { break }
    $pinged = @(Get-Content $pingedFile -ErrorAction SilentlyContinue)
    foreach ($p in @(Get-RefusedPings @(Get-RefusedItems -WorkspaceDir $ws) $pinged)) {
        if ((& $Ping $p.Text) -eq $false) { Write-LoopLog "refused-item ping failed, will retry: $($p.Text)"; continue }
        Add-Content $pingedFile $p.Id; Write-LoopLog "refused item pinged: $($p.Text)"
    }
    $now = & $Clock
    $depth = @{}; foreach ($l in $Lanes) { $depth[$l] = (Get-SendForecast -WorkspaceDir $ws -Now $now -Lane $l).Queued }
    $lane = @($Lanes | Sort-Object { $depth[$_] -ge $QueueTarget }, { [int]$dry[$_] }, { $depth[$_] }, { ($Lanes.IndexOf($_) - $i % $Lanes.Count + $Lanes.Count) % $Lanes.Count })[0]   # least queued, in turn on a tie; a lane whose last run added nothing goes last
    $made = (Get-DayTotal -WorkspaceDir $ws -Now $now -Depth) + (Get-SentToday $ws)
    $act = Get-LoopAction -DayTotal $depth[$lane] -Cap $QueueTarget -LastOutput $last -NoProgress $noProgress -StallLimit $StallLimit -BadRuns $bad
    switch ($act.Action) {
        'stop' { Write-LoopLog "stop: $($act.Reason)"; & $Ping "Loop stopped: $($act.Reason)"; break loop }
        'rest' {
            $wake = Get-NextWake $now $WakeHour
            Write-LoopLog "rest until ${wake}: $($act.Reason)"; & $Ping "Loop: $($act.Reason). Resting until $($wake.ToString('ddd HH:mm'))."
            & $Sleep $wake; $last = $null; $noProgress = 0; $bad = 0; $dry = @{}
        }
        'run' {
            $i++
            Write-LoopLog "run $i for ${lane}: $($act.Reason)"
            $last = & $Runner $lane $Batch
            try { Clear-ChainRun (Join-Path $ws "lanes/$lane") } catch { Write-LoopLog "stop: $($_.Exception.Message)"; & $Ping "Loop stopped: $($_.Exception.Message)"; break loop }   # the run is over, so its marker must not read as a live runner to the next one
            $after = (Get-DayTotal -WorkspaceDir $ws -Now (& $Clock) -Depth) + (Get-SentToday $ws)   # queued plus sent today, so sending does not look like no progress
            $noProgress = if ($after -le $made) { $noProgress + 1 } else { 0 }; $dry[$lane] = $after -le $made
            if ("$last" -match 'Run complete') { $bad = 0 } else {
                $bad++
                if ($bad -lt 3) { Write-LoopLog "run did not finish ($bad of 3), trying again in 5 minutes: $(@("$last" -split "\r?\n" | Where-Object { $_.Trim() })[-1])"; & $Sleep (Get-SgNow).AddMinutes(5) }
            }
        }
    }
}
$lock.Dispose()
