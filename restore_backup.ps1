# Restores deleted rows of one table from the latest backup.
# Assumes an identity key column named Id. Rows changed by UPDATE are not reverted.

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [string]$TableName
)

$Server    = "localhost\SQLEXPRESS"
$Database  = "HomeworkDB"
$BackupDir = "E:\SQL Task\backups"
$LogFile   = "E:\SQL Task\backups\restore.log"
$restoreDb = "${Database}_Restore"
$dropQuery = "IF DB_ID('$restoreDb') IS NOT NULL DROP DATABASE [$restoreDb];"

function Log($msg) {
    $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $msg"
    Add-Content -Path $LogFile -Value $line
    Write-Host $line
}

try {
    $conn = Connect-DbaInstance -SqlInstance $Server -TrustServerCertificate

    # Drop leftovers from a failed previous run, otherwise RESTORE fails with "database already exists"
    Invoke-DbaQuery -SqlInstance $conn -Query $dropQuery -EnableException

    $latestBackup = Get-ChildItem $BackupDir -Filter "$Database-*.bak" -File |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    if (-not $latestBackup) { throw "No backup found in $BackupDir" }
    $backupFile = $latestBackup.FullName
    Log "Using backup: $backupFile"

    $files = Invoke-DbaQuery -SqlInstance $conn -EnableException `
        -Query "RESTORE FILELISTONLY FROM DISK = N'$backupFile'"
    $dataLogical = ($files | Where-Object Type -eq 'D').LogicalName
    $logLogical  = ($files | Where-Object Type -eq 'L').LogicalName

    $paths       = Get-DbaDefaultPath -SqlInstance $conn
    $dataFile    = Join-Path $paths.Data "$restoreDb.mdf"
    $logFilePath = Join-Path $paths.Log  "${restoreDb}_log.ldf"

    $restoreQuery = @"
        RESTORE DATABASE [$restoreDb] FROM DISK = N'$backupFile' WITH
            MOVE N'$dataLogical' TO N'$dataFile',
            MOVE N'$logLogical'  TO N'$logFilePath',
            CHECKSUM;
"@
    Invoke-DbaQuery -SqlInstance $conn -Query $restoreQuery -EnableException
    Log "Backup restored as $restoreDb"

    # Get the list of columns in the table because IDENTITY_INSERT requires the column list to be specified
    $columns = Invoke-DbaQuery -SqlInstance $conn -Database $Database -EnableException `
        -Query "SELECT name FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.$TableName') ORDER BY column_id"
    if (-not $columns) { throw "Table dbo.$TableName not found in $Database" }
    $colList = ($columns.name | ForEach-Object { "[$_]" }) -join ', '

    # Copy back only rows missing from the live table: rows inserted after the backup stay and nothing is duplicated
    $insertQuery = @"
        SET IDENTITY_INSERT [dbo].[$TableName] ON;

        INSERT INTO [dbo].[$TableName] ($colList)
        SELECT $colList
        FROM [$restoreDb].[dbo].[$TableName] AS src
        WHERE NOT EXISTS (
            SELECT 1 FROM [dbo].[$TableName] AS dst
            WHERE dst.[Id] = src.[Id]
        );
        SELECT @@ROWCOUNT AS RestoredRows;

        SET IDENTITY_INSERT [dbo].[$TableName] OFF;
"@
    $result = Invoke-DbaQuery -SqlInstance $conn -Database $Database -Query $insertQuery -EnableException
    Log "Restored $($result.RestoredRows) missing rows into dbo.$TableName"

    Invoke-DbaQuery -SqlInstance $conn -Query $dropQuery -EnableException
    Log "Temporary database $restoreDb dropped"
}
catch {
    Log "FAILED: $_"
    if ($conn) {
        try   { Invoke-DbaQuery -SqlInstance $conn -Query $dropQuery -EnableException }
        catch { Log "Cleanup failed, drop $restoreDb manually: $_" }
    }
    exit 1
}
