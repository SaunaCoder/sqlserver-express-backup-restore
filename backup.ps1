$server    = "localhost\SQLEXPRESS"
$database  = "HomeworkDB"
$backupDir = "E:\SQL Task\backups"
$logFile   = "E:\SQL Task\backups\backup.log"
$retention = 7

function Log($msg) {
    Add-Content -Path $logFile -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $msg"
}

$file  = Join-Path $backupDir "$database-$(Get-Date -Format 'yyyyMMdd-HHmmss').bak"
$query = "BACKUP DATABASE [$database] TO DISK = '$file' WITH CHECKSUM;"

try {
    # Lab only: SQL Server Express uses a self-signed certificate. Encryption stays on.
    # In production the server has a certificate from the corporate CA and this flag is removed
    $conn = Connect-DbaInstance -SqlInstance $server -TrustServerCertificate

    Invoke-DbaQuery -SqlInstance $conn -Query $query -EnableException
    Log "OK: $file"

    # Delete old backups only after a successful new one, so a failing job never removes the last good backup.
    # 7 days is for the lab, in production retention is a business decision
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
