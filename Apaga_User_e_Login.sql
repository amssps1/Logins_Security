EXEC sp_MSforeachdb '
IF ''?'' NOT IN (''master'', ''model'', ''tempdb'') 
BEGIN 
    USE [?]

	IF DATABASE_PRINCIPAL_ID(''COFIDIS2000\Grp Gestao Pessoal'') IS NOT NULL
    BEGIN
	   ALTER AUTHORIZATION ON SCHEMA::[COFIDIS2000\Grp Gestao Pessoal] TO [dbo]
	   PRINT '' Apaguei: ''
	   PRINT ''?''
	   DROP USER IF EXISTS [COFIDIS2000\Grp Gestao Pessoal]
    END

END /*IF*/
'

use master
go
IF EXISTS (SELECT * FROM sys.server_principals WHERE name = 'COFIDIS2000\Grp Gestao Pessoal')
     DROP LOGIN [COFIDIS2000\Grp Gestao Pessoal];
	 PRINT ' Apaguei Login '

GO  








/*

--PEIXOTCA
--SILVAIV
--NOBREAN
--LIMPOAN
--AMORIMOZ
--BENTOPF
--MARQUEVA
--RATOAN
--DIASSN
--VIDALED
--ANUNCIFE
--PELAGITE
--GONCALFB
--LOUREMAR
--ALVESSO
--MODESTCR
--FOGACAGO
--DUARTESD
--SILVACA

---
--COFIDIS2000\Grp Servico Risk Management Read
--COFIDIS2000\grpSQLtoRiskManagement
--COFIDIS2000\Grp Controlo Permanente e Conformidade
--COFIDIS2000\Grp Risk Management Protecao Dados
 
--COFIDIS2000\Grp SQL Sector Analise Directo e Pos Abertura 
--COFIDIS2000\Grp Auditoria Interna 


-- RH
--COFIDIS2000\SQLgrpProjectoKPI
--COFIDIS2000\Grp Gestao Pessoal


*/