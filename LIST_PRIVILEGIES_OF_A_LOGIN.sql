


USE cofinet; -- Replace with your database name
GO

-- Database-Level Permissions
SELECT 
    'Database Level' AS Scope,
    pr.name AS PrincipalName,
    NULL AS ObjectName,
    NULL AS ObjectType,
    pe.state_desc AS PermissionState,
    pe.permission_name AS PermissionName
FROM sys.database_permissions pe
JOIN sys.database_principals pr ON pe.grantee_principal_id = pr.principal_id
WHERE pr.name = 'COFIDIS2000\GRP_SQL_SUPORTE_APP'

UNION ALL

-- Object-Level Permissions
SELECT 
    'Object Level' AS Scope,
    pr.name AS PrincipalName,
    obj.name AS ObjectName,
    obj.type_desc AS ObjectType,
    pe.state_desc AS PermissionState,
    pe.permission_name AS PermissionName
FROM sys.database_permissions pe
JOIN sys.objects obj ON pe.major_id = obj.object_id
JOIN sys.database_principals pr ON pe.grantee_principal_id = pr.principal_id
WHERE pr.name = 'COFIDIS2000\GRP_SQL_SUPORTE_APP'

UNION ALL

-- Role Membership
SELECT 
    'Role Membership' AS Scope,
    pr.name AS MemberName,
    r.name AS ObjectName,
    'Role' AS ObjectType,
    NULL AS PermissionState,
    NULL AS PermissionName
FROM sys.database_role_members rm
JOIN sys.database_principals r ON rm.role_principal_id = r.principal_id
JOIN sys.database_principals pr ON rm.member_principal_id = pr.principal_id
WHERE pr.name = 'COFIDIS2000\GRP_SQL_SUPORTE_APP';