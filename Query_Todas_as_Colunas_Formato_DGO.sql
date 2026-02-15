USE dba_db
GO
DECLARE @DatabaseName NVARCHAR(255);
DECLARE @SQL NVARCHAR(MAX);

-- Create a temporary table to store results from all databases
DROP TABLE IF EXISTS ##SchemaResults;

CREATE TABLE ##SchemaResults (
    DatabaseName NVARCHAR(255),
    SchemaName NVARCHAR(255),
    TableName NVARCHAR(255),
    ColumnName NVARCHAR(255),
    DataType NVARCHAR(255),
    Length INT,
    ConstraintType NVARCHAR(10), -- Will store 'PK', 'FK' or NULL
    ExtendedProperty VARCHAR(255)
);

-- Cursor to loop through user databases
DECLARE db_cursor CURSOR FOR
SELECT name FROM sys.databases
WHERE database_id > 4  -- Excludes system databases (master, tempdb, model, msdb)
AND name IN ( 'AdministracaoSistemas',
 'ASPState',
 'BDSCAPortReal',
 'CC',
 'CobrancasDAH',
 'CofidisPayCore',
 'Cofinet',
 'Comunicacoes',
 'ContactCenter360',
 'db_cofidis_dah',
 'DevContactCenter360',
 'DotNetNuke',
 'DSTI')

AND state_desc = 'ONLINE';  -- Only online databases

OPEN db_cursor;
FETCH NEXT FROM db_cursor INTO @DatabaseName;

WHILE @@FETCH_STATUS = 0
BEGIN
    -- Dynamic SQL to execute on each database
    SET @SQL = '
    USE [' + @DatabaseName + '];

    INSERT INTO ##SchemaResults
    SELECT 
        ''' + @DatabaseName + ''' AS DatabaseName,
        s.name AS SchemaName,
        t.name AS TableName,
        c.name AS ColumnName,
        ty.name AS DataType,
        c.max_length AS Length,
        
        CASE 
            WHEN pk.ColumnName IS NOT NULL THEN ''PK''
            WHEN fk.ColumnName IS NOT NULL THEN ''FK''
            ELSE NULL 
        END AS ConstraintType,
        -- Convert Extended Property to NVARCHAR
        CONVERT(VARCHAR(255), ep.value) AS ExtendedProperty
    FROM sys.schemas s
    JOIN sys.tables t ON s.schema_id = t.schema_id
    JOIN sys.columns c ON t.object_id = c.object_id
    JOIN sys.types ty ON c.user_type_id = ty.user_type_id
    LEFT JOIN sys.extended_properties ep 
        ON ep.major_id = t.object_id 
        AND ep.minor_id = c.column_id 
        AND ep.name = ''MS_Description'' -- Retrieves column descriptions (if any)
    -- Join to check for Primary Key
    LEFT JOIN (
        SELECT kc.object_id, c.name AS ColumnName
        FROM sys.key_constraints kc
        JOIN sys.index_columns ic ON kc.parent_object_id = ic.object_id AND kc.unique_index_id = ic.index_id
        JOIN sys.columns c ON ic.object_id = c.object_id AND ic.column_id = c.column_id
        WHERE kc.type = ''PK''
    ) pk ON pk.object_id = t.object_id AND pk.ColumnName = c.name
    -- Join to check for Foreign Key
    LEFT JOIN (
        SELECT fkc.parent_object_id, c.name AS ColumnName
        FROM sys.foreign_keys fk
        JOIN sys.foreign_key_columns fkc ON fk.object_id = fkc.constraint_object_id
        JOIN sys.columns c ON fkc.parent_object_id = c.object_id AND fkc.parent_column_id = c.column_id
    ) fk ON fk.parent_object_id = t.object_id AND fk.ColumnName = c.name
    ORDER BY s.name, t.name, c.column_id;
    ';

    -- Execute dynamic SQL
    EXEC sp_executesql @SQL;

    FETCH NEXT FROM db_cursor INTO @DatabaseName;
END

CLOSE db_cursor;
DEALLOCATE db_cursor;

-- Display the results
SELECT * FROM ##SchemaResults
ORDER BY DatabaseName, SchemaName, TableName, ColumnName;


--INSERT INTO OPENROWSET('Microsoft.ACE.OLEDB.12.0',
--    'Excel 12.0 Xml;Database=E:\tmp\ExportedData.xlsx;',
--    'SELECT * FROM [Sheet1$]')
--SELECT * FROM #Results;


--EXEC sp_MSset_oledb_prop N'Microsoft.ACE.OLEDB.12.0', N'AllowInProcess', 1;

---- Export results to CSV (Optional)
DECLARE @cmd VARCHAR(8000);
SET @cmd = 'bcp "SELECT * FROM tempdb..##SchemaResults order by DatabaseName" queryout "C:\SQL2022\Data_Catalog\ExportedData.csv" -c -t, -T -S ' + @@SERVERNAME;
EXEC xp_cmdshell @cmd;

-- Drop temporary table (optional)
--DROP TABLE #Results;


----For Office 2003 (.XLS) format
--INSERT INTO OPENROWSET ('Microsoft.Jet.OLEDB.4.0', 'Excel 8.0;Database=c:\contact.xls;','SELECT * FROM [Sheet1$]')SELECT * FROM #Results
  
--For Office 2007 (.XLSX) format
--INSERT INTO OPENROWSET ('Microsoft.ACE.OLEDB.12.0', 'Excel 8.0;Database=e:\tmp\contact.xlsx;','SELECT * FROM [Sheet1$]')SELECT * FROM #Results