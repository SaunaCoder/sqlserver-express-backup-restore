CREATE DATABASE HomeworkDB;
GO

USE HomeworkDB;
GO

CREATE TABLE dbo.Orders (
    -- BIGINT because at 1M rows a day, we will reach the max value of INT in ~6 years
    Id BIGINT IDENTITY(1,1) NOT NULL,
    CustomerId INT NOT NULL,
    -- UTC avoids daylight saving and time zone issues
    CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_Orders_CreatedAt DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_Orders PRIMARY KEY CLUSTERED (Id)
);
GO


-- Add 10000 random values to the Orders table
INSERT INTO dbo.Orders (CustomerId, CreatedAt)
SELECT TOP (10000)
    ABS(CHECKSUM(NEWID())) % 100 + 1,
    DATEADD(SECOND, -(ABS(CHECKSUM(NEWID())) % 31536000), SYSUTCDATETIME())
FROM sys.all_objects a
CROSS JOIN sys.all_objects b;
GO
