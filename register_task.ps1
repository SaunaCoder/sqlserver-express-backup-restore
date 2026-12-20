# Schedules backup.ps1 to run daily at midnight.
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"E:\SQL Task\scripts\backup.ps1`""
$trigger = New-ScheduledTaskTrigger -Daily -At 12:00AM
Register-ScheduledTask -TaskName "BackupDB" -Action $action -Trigger $trigger
