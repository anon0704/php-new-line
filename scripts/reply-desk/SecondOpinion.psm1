# second-opinions.csv in a lane: a blind second answer to each reply we answered, and whether it differs materially from what went.
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'ReplyDrafts.psm1')

function Read-Opinions([string]$LaneDir) { $p = Join-Path $LaneDir 'second-opinions.csv'; if (Test-Path -LiteralPath $p) { @(Import-Csv -LiteralPath $p) } else { @() } }

function Get-OpinionDue([string]$WorkspaceDir, [int]$AgeMinutes = 0, [datetime]$Now = (Get-SgNow)) {
    # Answered or skipped drafts of the last 3 days with no verdict yet, oldest first.
    $judged = @{}; foreach ($l in Get-ReplyLanes $WorkspaceDir) { foreach ($o in Read-Opinions $l.FullName | Where-Object verdict) { $judged["$($l.Name)|$($o.draft_no)"] = $true } }
    @(Get-AnsweredDraft $WorkspaceDir | Where-Object { $_.Status -in 'sent', 'skipped' -and $_.Replies -and -not $judged["$($_.Lane)|$($_.DraftNo)"] -and [datetime]$_.Time -gt $Now.AddDays(-3) -and [datetime]$_.Time -le $Now.AddMinutes(-$AgeMinutes) } | Sort-Object Time)
}

function Set-Opinion([string]$LaneDir, [int]$DraftNo, [hashtable]$Set) {
    Invoke-WithReplyDraftLock $LaneDir {
        $all = @(Read-Opinions $LaneDir); $r = $all | Where-Object { [int]$_.draft_no -eq $DraftNo }
        if (-not $r) { $r = [pscustomobject]@{ draft_no = $DraftNo; time = ''; action = ''; text = ''; verdict = ''; why = '' }; $all += $r }
        foreach ($c in $Set.Keys) { $r.$c = $Set[$c] }
        $r.time = (Get-SgNow).ToString('s')
        $p = Join-Path $LaneDir 'second-opinions.csv'
        $all | Export-Csv -LiteralPath "$p.tmp" -Encoding utf8; Move-Item -LiteralPath "$p.tmp" -Destination $p -Force
    }
}

Export-ModuleMember -Function Read-Opinions, Get-OpinionDue, Set-Opinion
