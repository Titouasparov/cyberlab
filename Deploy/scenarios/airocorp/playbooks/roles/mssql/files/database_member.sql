-- Runs inside the target database (invoke_sql.ps1 -Database). Parameters: @login, @roles (comma separated)
-- Gives the existing login @login a user of the same name, member of @roles. Roles it already has and
-- are not listed are left as they are. Returns 1 when something changed.
SET NOCOUNT ON;
DECLARE @changed bit = 0, @sql nvarchar(max);

IF DATABASE_PRINCIPAL_ID(@login) IS NULL
BEGIN
    SET @sql = N'CREATE USER ' + QUOTENAME(@login) + N' FOR LOGIN ' + QUOTENAME(@login);
    EXEC (@sql);
    SET @changed = 1;
END

-- One ALTER ROLE per listed role the user is not member of yet
SELECT @sql = STRING_AGG(N'ALTER ROLE ' + QUOTENAME(TRIM(value)) + N' ADD MEMBER ' + QUOTENAME(@login), N'; ')
FROM STRING_SPLIT(@roles, N',')
WHERE TRIM(value) <> N'' AND ISNULL(IS_ROLEMEMBER(TRIM(value), @login), 0) = 0;

IF @sql IS NOT NULL
BEGIN
    EXEC (@sql);
    SET @changed = 1;
END

SELECT @changed;
