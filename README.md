# SQL Server Express: backup and table restore

Homework for the Junior Infrastructure Engineer (MS SQL) position.

## What's here

- `create_db.sql` - sample database with an Orders table and 10,000 test rows
- `backup.ps1` - full backup with CHECKSUM, deletes backups older than 7 days only after a successful new one, writes a log
- `register_task.ps1` - schedules the backup daily with Windows Task Scheduler (SQL Server Express has no SQL Agent)
- `restore_backup.ps1` - restores one table from the latest backup

## How the table restore works

SQL Server can't restore a single table, so the script restores the latest backup as a temporary database, copies back the rows missing from the live table, and drops the temporary database. Rows inserted after the backup are kept. Rows changed by UPDATE are not reverted.

## Requirements

- SQL Server 2025 Express (named instance `SQLEXPRESS`)
- PowerShell 5.1 and the dbatools module
- sqlcmd

## Usage

    sqlcmd -S localhost\SQLEXPRESS -E -C -i create_db.sql
    .\register_task.ps1
    .\restore_backup.ps1 -TableName Orders

Paths in the scripts point to `E:\SQL Task\` - change them for your machine.
