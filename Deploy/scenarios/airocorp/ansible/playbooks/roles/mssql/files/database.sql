-- Parameter: @database
-- Creates the database if it does not exist. Returns 1 when it was created.
SET NOCOUNT ON;
DECLARE @changed bit = 0, @sql nvarchar(max);

IF DB_ID(@database) IS NULL
BEGIN
    SET @sql = N'CREATE DATABASE ' + QUOTENAME(@database);
    EXEC (@sql);
    SET @changed = 1;
END

SELECT @changed;
