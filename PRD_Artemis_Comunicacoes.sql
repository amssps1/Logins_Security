----- TDE --- 
-- ARTEMIS
 
/*
USE master;
GO
CREATE MASTER KEY ENCRYPTION BY PASSWORD = '+COareQ9vLL&zFMDjgE&DcZ';

OPEN MASTER KEY DECRYPTION BY PASSWORD = '+COareQ9vLL&zFMDjgE&DcZ';
GO

BACKUP MASTER KEY TO FILE = 'X:\SQL_TDE\Artemis_MasterKey.key'
ENCRYPTION BY PASSWORD = '+COareQ9vLL&zFMDjgE&DcZ'

GO

Use master;
GO
BACKUP SERVICE MASTER KEY 
TO FILE = 'X:\SQL_TDE\Artemis_SvcMasterKey.key'
ENCRYPTION BY PASSWORD = '+COareQ9vLL&zFMDjgE&DcZ';


*/
---
-- Criar o certificado

Use master;
GO
CREATE CERTIFICATE Artemis_db_Comunicacoes
    WITH SUBJECT = 'Artemis_db_Comunicacoes_Cert',
	EXPIRY_DATE = '20480320';
GO


BACKUP CERTIFICATE Artemis_db_Comunicacoes
 TO FILE = N'X:\SQL_TDE\Artemis_db_Comunicacoes.cer'
 WITH PRIVATE KEY(
  FILE = 'X:\SQL_TDE\Artemis_db_Comunicacoes.pvk',
  ENCRYPTION BY PASSWORD = 'IJcNwEeOUT9NFrFawoW7{ey')
 ;


 -- Check that the certificate was created above
select name
   , pvt_key_encryption_type_desc
   , issuer_name
   , subject
   , expiry_date
   , start_date
from sys.certificates
where name = 'Artemis_db_Comunicacoes';



USE [Comunicacoes]
GO  
CREATE DATABASE ENCRYPTION KEY  
WITH ALGORITHM = AES_256  
ENCRYPTION BY SERVER CERTIFICATE Artemis_db_Comunicacoes;  
GO  

USE master
GO
ALTER DATABASE [Comunicacoes]  
SET ENCRYPTION ON;  
GO 


--monitor encryption progress
SELECT db_name(database_id), encryption_state, percent_complete, key_algorithm, key_length
FROM sys.dm_database_encryption_keys
GO    

-- List Databases Encrypted
SELECT
    db.name,
    db.is_encrypted,
    dm.encryption_state,
    dm.percent_complete,
    dm.key_algorithm,
    dm.key_length
FROM
    sys.databases db
    LEFT OUTER JOIN sys.dm_database_encryption_keys dm
        ON db.database_id = dm.database_id;
GO

------------##############################
-- ##############################

-- AGORA É CORRER A SCRIPT DO SECUNDARIO
-- CREATE MASTER KEY
-- OPEN MASTER KEY COM BACKUP
-- CRIAR O CERTIFICADO COM BASE NO FICHEIRO DO PRIMARIO


USE [master]

BACKUP DATABASE [Comunicacoes] TO DISK = N'E:\backup\Comunicacoes.bak'
WITH NOFORMAT, NOINIT,COMPRESSION, SKIP, NOREWIND, NOUNLOAD,  STATS = 10 
Go
BACKUP LOG [Comunicacoes] TO DISK = N'E:\backup\Comunicacoes.trn'
 WITH NOFORMAT, NOINIT,SKIP, NOREWIND, NOUNLOAD,  STATS = 10
Go

--


USE master

GO

ALTER AVAILABILITY GROUP AG

ADD DATABASE [Comunicacoes]

GO




