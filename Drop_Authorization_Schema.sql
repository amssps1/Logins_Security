
SELECT s.name
FROM sys.schemas s
WHERE s.principal_id = USER_ID('COFIDIS2000\Grp Servico Desenvolvimento de Cartoes');


ALTER AUTHORIZATION ON SCHEMA::rgc TO dbo;

DROP USER IF EXISTS[COFIDIS2000\Grp Servico Desenvolvimento de Cartoes] 