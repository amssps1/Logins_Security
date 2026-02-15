
CREATE TABLE #UsersToDelete (
    UserName NVARCHAR(128),
    LoginName NVARCHAR(128)
);

-- Insira os usuários e logins na tabela temporária
-- Substitua estes valores pelos seus usuários e logins
INSERT INTO #UsersToDelete (UserName, LoginName)
VALUES 
('dbUser1', 'loginUser1'),
('dbUser2', 'loginUser2'),
('dbUser3', 'loginUser3');

-- Declarar variáveis
DECLARE @DatabaseName NVARCHAR(128);
DECLARE @UserName NVARCHAR(128);
DECLARE @LoginName NVARCHAR(128);
DECLARE @SQL NVARCHAR(MAX);

-- Cursor para iterar sobre todas as bases de dados, exceto as de sistema
DECLARE db_cursor CURSOR FOR
SELECT name 
FROM sys.databases
WHERE name NOT IN ('master', 'tempdb', 'model', 'msdb');

OPEN db_cursor;
FETCH NEXT FROM db_cursor INTO @DatabaseName;

WHILE @@FETCH_STATUS = 0
BEGIN
    PRINT 'Verifica DB: ' + @DatabaseName;
    
    -- Alternar para cada base de dados
    SET @SQL = N'USE [' + @DatabaseName + ']';
    EXEC sp_executesql @SQL;
    
    -- Cursor para iterar sobre a lista de usuários a serem removidos
    DECLARE UserCursor CURSOR FOR
    SELECT UserName, LoginName
    FROM #UsersToDelete;

    OPEN UserCursor;
    FETCH NEXT FROM UserCursor INTO @UserName, @LoginName;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Verificar e eliminar o usuário do banco de dados, se existir
        IF EXISTS (SELECT 1 FROM sys.database_principals WHERE name = @UserName)
        BEGIN
            SET @SQL = N'DROP USER [' + @UserName + ']';
            EXEC sp_executesql @SQL;
            PRINT 'User ' + @UserName + ' deleted from database ' + @DatabaseName;
        END

        FETCH NEXT FROM UserCursor INTO @UserName, @LoginName;
    END;

    CLOSE UserCursor;
    DEALLOCATE UserCursor;

    FETCH NEXT FROM db_cursor INTO @DatabaseName;
END;

CLOSE db_cursor;
DEALLOCATE db_cursor;

-- Agora, eliminamos os logins no nível do servidor
DECLARE LoginCursor CURSOR FOR
SELECT LoginName
FROM #UsersToDelete;

OPEN LoginCursor;
FETCH NEXT FROM LoginCursor INTO @LoginName;

WHILE @@FETCH_STATUS = 0
BEGIN
    -- Eliminar o login do servidor, se existir
    IF EXISTS (SELECT 1 FROM sys.server_principals WHERE name = @LoginName)
    BEGIN
        SET @SQL = N'DROP LOGIN [' + @LoginName + ']';
        EXEC sp_executesql @SQL;
        PRINT 'Login ' + @LoginName + ' deleted from the server.';
    END

    FETCH NEXT FROM LoginCursor INTO @LoginName;
END;

CLOSE LoginCursor;
DEALLOCATE LoginCursor;

-- Limpar a tabela temporária
DROP TABLE #UsersToDelete;

PRINT 'Terminou.';
