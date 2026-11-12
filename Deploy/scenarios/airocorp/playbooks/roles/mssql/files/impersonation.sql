-- Parameters: @login, @login_password, @service_login (DOMAIN\gmsa$)
-- @login (SQL login) can impersonate @service_login, which can impersonate sa.
-- Returns 1 when something changed.
SET NOCOUNT ON;
DECLARE @changed bit = 0, @sql nvarchar(max);

-- SQL login used by the applications and DBeaver
IF SUSER_ID(@login) IS NULL
BEGIN
    SET @sql = N'CREATE LOGIN ' + QUOTENAME(@login) + N' WITH PASSWORD = ' + QUOTENAME(@login_password, '''')
        + N', CHECK_POLICY = OFF, DEFAULT_DATABASE = [master]';
    EXEC (@sql);
    SET @changed = 1;
END
ELSE IF PWDCOMPARE(@login_password, (SELECT password_hash FROM sys.sql_logins WHERE name = @login)) = 0
BEGIN
    SET @sql = N'ALTER LOGIN ' + QUOTENAME(@login) + N' WITH PASSWORD = ' + QUOTENAME(@login_password, '''');
    EXEC (@sql);
    SET @changed = 1;
END

-- gMSA running the service
IF SUSER_ID(@service_login) IS NULL
BEGIN
    SET @sql = N'CREATE LOGIN ' + QUOTENAME(@service_login) + N' FROM WINDOWS';
    EXEC (@sql);
    SET @changed = 1;
END

-- @login -> @service_login
IF NOT EXISTS (
    SELECT 1 FROM sys.server_permissions
    WHERE class = 101 AND permission_name = N'IMPERSONATE' AND state = 'G'
      AND grantee_principal_id = SUSER_ID(@login) AND major_id = SUSER_ID(@service_login)
)
BEGIN
    SET @sql = N'GRANT IMPERSONATE ON LOGIN::' + QUOTENAME(@service_login) + N' TO ' + QUOTENAME(@login);
    EXEC (@sql);
    SET @changed = 1;
END

-- @service_login -> sa
IF NOT EXISTS (
    SELECT 1 FROM sys.server_permissions
    WHERE class = 101 AND permission_name = N'IMPERSONATE' AND state = 'G'
      AND grantee_principal_id = SUSER_ID(@service_login) AND major_id = SUSER_ID(N'sa')
)
BEGIN
    SET @sql = N'GRANT IMPERSONATE ON LOGIN::[sa] TO ' + QUOTENAME(@service_login);
    EXEC (@sql);
    SET @changed = 1;
END

SELECT @changed;
