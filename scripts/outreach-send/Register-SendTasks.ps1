# Registers this machine's four outreach tasks for the current user (run once in setup; see docs/setup.md):
#   'Outreach morning report' daily 8:30: WhatsApps the report chat yesterday's report
#   'Outreach due sends'      every 10 minutes, 8:00-20:00: sends queued emails and WhatsApps that are due
#   'Outreach timeout pings'  every hour, 9:00-24:00: the hour's send report, and a Telegram ping while any send's result is unknown
#   'Outreach reply desk'     every minute, all day: records WhatsApp replies, has each answered, and reports it to the lane's notify chat
# Times are this PC's clock, which must be on Singapore time. Remove with Unregister-ScheduledTask.
$pwsh = (Get-Command pwsh).Source
function New-Repeating([string]$Name, [string]$Script, [int]$EveryMinutes, [int]$Hours, [string]$At = '09:00') {
    $action = New-ScheduledTaskAction -Execute $pwsh -Argument "-NoProfile -WindowStyle Hidden -File `"$(Join-Path $PSScriptRoot $Script)`""
    $trigger = New-ScheduledTaskTrigger -Daily -At $At
    $trigger.Repetition = (New-ScheduledTaskTrigger -Once -At $At -RepetitionInterval (New-TimeSpan -Minutes $EveryMinutes) -RepetitionDuration (New-TimeSpan -Hours $Hours)).Repetition
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 30)
    Register-ScheduledTask -TaskName $Name -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null
    "registered: $Name"
}
New-Repeating 'Outreach due sends' 'Invoke-DueSends.ps1' 10 12 '08:00'
New-Repeating 'Outreach timeout pings' 'Send-TimeoutPings.ps1' 60 15
New-Repeating 'Outreach reply desk' '..\reply-desk\Invoke-ReplyDesk.ps1' 1 24 '00:00'

$action = New-ScheduledTaskAction -Execute $pwsh -Argument "-NoProfile -WindowStyle Hidden -File `"$(Join-Path $PSScriptRoot 'Send-MorningReport.ps1')`""
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 10)
Register-ScheduledTask -TaskName 'Outreach morning report' -Action $action -Trigger (New-ScheduledTaskTrigger -Daily -At '08:30') -Settings $settings -Force | Out-Null
'registered: Outreach morning report'
