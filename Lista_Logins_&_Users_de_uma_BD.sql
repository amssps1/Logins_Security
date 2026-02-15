-- ListaPrincipals e Users de uma BD

SET NOCOUNT ON;
DROP TABLE IF EXISTS #Logins;
DROP TABLE IF EXISTS #Users;
DECLARE @DB sysname = DB_NAME();
DECLARE @DefaultSqlLoginPassword nvarchar(200) = N'ChangeMe!#2025';

------------------------------------------------------------
-- 1) Users e logins
------------------------------------------------------------
;WITH U AS
(
    SELECT
        dp.principal_id,
        dp.sid                   AS DbUserSID,
        dp.name                  AS UserName,
        dp.[type]                AS UserType,
        dp.default_schema_name   AS DefaultSchema,
        sp.name                  AS LoginName,
        sp.[type]                AS LoginType,
        sp.sid                   AS LoginSID,
        sp.principal_id          AS ServerPrincipalId
    FROM sys.database_principals dp
    LEFT JOIN master.sys.server_principals sp
        ON dp.sid = sp.sid
    WHERE dp.[type] IN ('S','U','G')
      AND dp.name NOT IN ('dbo','guest','INFORMATION_SCHEMA','sys')
),
LoginData AS
(
    SELECT
        COALESCE(u.LoginName, u.UserName) AS LoginPrincipal,
        COALESCE(u.LoginType,
                 CASE WHEN u.UserType IN ('U','G') THEN u.UserType ELSE 'S' END) AS LoginType,
        COALESCE(u.LoginSID, u.DbUserSID) AS LoginSID
    FROM U u
)
SELECT DISTINCT
    ld.LoginPrincipal,
    ld.LoginType,
    ld.LoginSID,
    sl.password_hash,
    sl.default_database_name,
    sl.default_language_name
INTO #Logins
FROM LoginData ld
LEFT JOIN master.sys.sql_logins sl
  ON sl.sid = ld.LoginSID;

-- Users
;WITH U AS
(
    SELECT
        dp.name                  AS UserName,
        dp.[type]                AS UserType,
        dp.default_schema_name   AS DefaultSchema,
        COALESCE(sp.name, dp.name) AS TargetLoginName
    FROM sys.database_principals dp
    LEFT JOIN master.sys.server_principals sp
        ON dp.sid = sp.sid
    WHERE dp.[type] IN ('S','U','G')
      AND dp.name NOT IN ('dbo','guest','INFORMATION_SCHEMA','sys')
)
SELECT * INTO #Users FROM U;

------------------------------------------------------------
-- 2) Script de criação de Logins
------------------------------------------------------------
SELECT
    CASE
        WHEN L.LoginType = 'S' AND L.password_hash IS NOT NULL THEN
N'IF NOT EXISTS (SELECT 1 FROM master.sys.server_principals WHERE name = N''' + L.LoginPrincipal + N''')
BEGIN
    PRINT N''-- CREATE LOGIN (SQL com HASH) ' + L.LoginPrincipal + N''';
    CREATE LOGIN ' + QUOTENAME(L.LoginPrincipal) + N'
        WITH PASSWORD = ' + CONVERT(nvarchar(max), L.password_hash, 1) + N' HASHED,
             CHECK_POLICY = OFF, CHECK_EXPIRATION = OFF,
             SID = ' + CONVERT(nvarchar(max), L.LoginSID, 1)
             + CASE WHEN L.default_database_name IS NOT NULL THEN N',' + N' DEFAULT_DATABASE = ' + QUOTENAME(L.default_database_name) ELSE N'' END
             + CASE WHEN L.default_language_name IS NOT NULL THEN N',' + N' DEFAULT_LANGUAGE = ' + QUOTENAME(L.default_language_name) ELSE N'' END
             + N';
END
' + CHAR(13) + 'GO'
        WHEN L.LoginType = 'S' AND L.password_hash IS NULL THEN
N'IF NOT EXISTS (SELECT 1 FROM master.sys.server_principals WHERE name = N''' + L.LoginPrincipal + N''')
BEGIN
    PRINT N''-- CREATE LOGIN (SQL com password placeholder) ' + L.LoginPrincipal + N''';
    CREATE LOGIN ' + QUOTENAME(L.LoginPrincipal) + N'
        WITH PASSWORD = N''' + @DefaultSqlLoginPassword + N''',
             CHECK_POLICY = ON, CHECK_EXPIRATION = ON,
             SID = ' + CONVERT(nvarchar(max), L.LoginSID, 1) + N';
END
' + CHAR(13) + 'GO'
        WHEN L.LoginType IN ('U','G') THEN
N'IF NOT EXISTS (SELECT 1 FROM master.sys.server_principals WHERE name = N''' + L.LoginPrincipal + N''')
BEGIN
    PRINT N''-- CREATE LOGIN (WINDOWS) ' + L.LoginPrincipal + N''';
    CREATE LOGIN ' + QUOTENAME(L.LoginPrincipal) + N' FROM WINDOWS;
END
' + CHAR(13) 
        ELSE
N'-- Tipo de login não tratado: ' + L.LoginPrincipal
    END AS ScriptLine
FROM #Logins L
ORDER BY ScriptLine;

------------------------------------------------------------
-- 3) Script de criação de Users na BD
------------------------------------------------------------
SELECT
N'IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N''' + U.UserName + N''')
BEGIN
    PRINT N''-- CREATE USER ' + U.UserName + N' (login: ' + U.TargetLoginName + N')'';
    CREATE USER ' + QUOTENAME(U.UserName) + N' FOR LOGIN ' + QUOTENAME(U.TargetLoginName)
    + CASE WHEN U.DefaultSchema IS NOT NULL THEN N' WITH DEFAULT_SCHEMA = ' + QUOTENAME(U.DefaultSchema) ELSE N'' END
    + N';
END
' + CHAR(13) 
AS ScriptLine
FROM #Users U
ORDER BY ScriptLine;
