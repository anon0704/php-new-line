# Tests for scripts/outreach-send/New-SendTestLane.ps1, on invented routes only. Nothing is sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\chain\Chain.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendLog.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force
$script = Join-Path $PSScriptRoot '..\scripts\outreach-send\New-SendTestLane.ps1'

$ws = New-TestLane
$r = @{ WorkspaceDir = $ws; Email = 'owner@example.com'; Mobile = '9000 0009'; LinkedIn = 'https://www.linkedin.com/in/example-owner'; PortalUrl = 'https://jobs.example.com/posting/1'; ReplyOwner = 'Test Owner' }
& $script @r | Out-Null
$lane = Join-Path $ws 'lanes/send-test'; $folder = 'send-test-company-test-only'; $key = 'TEST:SEND-TEST-1'
$d = Join-Path $lane "prospects/$folder"

Assert-True (Test-Path "$lane/lane.md") 'lane created'
Assert-Equal 'Test Owner' (Get-ReplyOwner $lane) 'reply owner set'
Assert-Equal 'pack-ready' (Get-Company $lane $key).status 'company at pack-ready'
$routes = @(Get-Content "$d/contacts.md" | Where-Object { $_ -match '^- ' } | ForEach-Object { ($_ -split ': ', 2)[1] })
Assert-Equal (@($r.Email, $r.Mobile, $r.LinkedIn, $r.PortalUrl) -join '|') ($routes -join '|') 'contacts.md holds exactly the routes'
Assert-True ((Get-Content "$d/email.md" -Raw) -match '(?m)^Subject: ') 'email has a Subject line'
Assert-Equal "To: $($r.LinkedIn)" (Get-Content "$d/outbox/linkedin-note-1.txt" -TotalCount 1) 'LinkedIn outbox file starts with its To line'
Assert-True ((Get-Content "$d/outbox/linkedin-note-1.txt" -Raw).Length -lt 300) 'LinkedIn note under 300 characters'
Assert-True (-not (Get-Content "$lane/lane.md" -Raw).Contains('linkedin_notes_')) 'lane.md has no linkedin_notes keys'
Assert-True ([IO.File]::ReadAllBytes("$d/image.png")[1..3] -join ',' -eq '80,78,71') 'PNG written'
Assert-True ((Get-Content "$d/portal-cv.pdf" -Raw).StartsWith('%PDF-')) 'PDF written'
foreach ($c in @(@('email', $r.Email, 'email.md'), @('whatsapp', $r.Mobile, 'whatsapp.md'), @('linkedin', $r.LinkedIn, 'outbox/linkedin-note-1.txt'), @('portal', $r.PortalUrl, 'portal-cv.pdf'))) {
    Assert-Equal '' (Test-Sendable $lane $c[0] $key $folder $c[1] (Join-Path $d $c[2])) "Test-Sendable passes for $($c[0])"
}
$batch = Get-ChainBatch -LaneDir $lane -Batch 1
Assert-Equal 'review' ($batch.Prospects.NextStage -join ',') 'the chain finds the prospect folder and resumes at review'
Assert-Throws { & $script @r } 'a second run refuses'

Remove-Item -Recurse -Force $ws
Complete-Test
