$server    = "localhost\SQLEXPRESS"
$database  = "HomeworkDB"
# Lab only: SQL Express uses a self-signed certificate. Encryption stays on
# In production the server has a certificate from the corporate CA and this flag is removed
$conn = Connect-DbaInstance -SqlInstance $server -TrustServerCertificate
$backupDir = "E:\SQL Task\backups"
$logFile   = "E:\SQL Task\backups\backup.log"
$retention = 7

# A simple logging function to write messages to the log file and console
function Log($msg) {
    Add-Content -Path $logFile -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $msg"
}

$file  = Join-Path $backupDir "$database-$(Get-Date -Format 'yyyyMMdd-HHmmss').bak"
$query = "BACKUP DATABASE [$database] TO DISK = '$file' WITH CHECKSUM;"

<#
    Delete old backups only if the backup was successful. 7 days was chosen as a reasonable retention period for this task,
    but in a real-world scenario, the retention period should be determined based on business requirements and storage capacity
#>
try {
    Invoke-DbaQuery -SqlInstance $conn -Query $query -EnableException
    Log "OK: $file"

    Get-ChildItem $backupDir -Filter "$database-*.bak" -File |
        Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$retention) } |
        ForEach-Object {
            Remove-Item $_.FullName -Force
            Log "Deleted: $($_.Name)"
        }
}
catch {
    Log "FAILED: $_"
    exit 1
}