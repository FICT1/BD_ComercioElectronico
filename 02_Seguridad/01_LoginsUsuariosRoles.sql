/* Seguridad: 2 logins, 2 usuarios, 2 roles, mínimo privilegio.
   Ejecutar después de 05_ObjetosProgramables y luego 02_PermisosObjetos.sql */
USE master;
GO
IF SUSER_ID('lg_operador') IS NULL CREATE LOGIN lg_operador WITH PASSWORD = 'Operador#2026!', CHECK_POLICY = ON, DEFAULT_DATABASE = ComercioElectronicoDB;
IF SUSER_ID('lg_auditor')  IS NULL CREATE LOGIN lg_auditor  WITH PASSWORD = 'Auditor#2026!',  CHECK_POLICY = ON, DEFAULT_DATABASE = ComercioElectronicoDB;
GO
USE ComercioElectronicoDB;
GO
IF DATABASE_PRINCIPAL_ID('usr_operador') IS NULL CREATE USER usr_operador FOR LOGIN lg_operador;
IF DATABASE_PRINCIPAL_ID('usr_auditor')  IS NULL CREATE USER usr_auditor  FOR LOGIN lg_auditor;
IF DATABASE_PRINCIPAL_ID('rol_operador_ventas') IS NULL CREATE ROLE rol_operador_ventas;
IF DATABASE_PRINCIPAL_ID('rol_auditor')         IS NULL CREATE ROLE rol_auditor;
ALTER ROLE rol_operador_ventas ADD MEMBER usr_operador;
ALTER ROLE rol_auditor         ADD MEMBER usr_auditor;
GO
/* Operador: lee catálogo/pedidos, opera SOLO mediante procedimientos; sin DELETE; sin auditoría */
GRANT SELECT ON dbo.Clientes        TO rol_operador_ventas;
GRANT SELECT ON dbo.Direcciones     TO rol_operador_ventas;
GRANT SELECT ON dbo.Categorias      TO rol_operador_ventas;
GRANT SELECT ON dbo.Productos       TO rol_operador_ventas;
GRANT SELECT ON dbo.Pedidos         TO rol_operador_ventas;
GRANT SELECT ON dbo.DetallePedido   TO rol_operador_ventas;
GRANT SELECT ON dbo.Pagos           TO rol_operador_ventas;
GRANT SELECT ON dbo.Envios          TO rol_operador_ventas;
GRANT SELECT ON dbo.Transportistas  TO rol_operador_ventas;
DENY  SELECT ON dbo.AuditoriaPedidos TO rol_operador_ventas;
DENY  DELETE ON SCHEMA::dbo          TO rol_operador_ventas;
/* Auditor: solo lectura de pedidos, auditoría y vistas; sin datos personales */
GRANT SELECT ON dbo.Pedidos          TO rol_auditor;
GRANT SELECT ON dbo.Pagos            TO rol_auditor;
GRANT SELECT ON dbo.AuditoriaPedidos TO rol_auditor;
DENY  SELECT ON dbo.Clientes         TO rol_auditor;
DENY  SELECT ON dbo.Direcciones      TO rol_auditor;
DENY  INSERT, UPDATE, DELETE ON SCHEMA::dbo TO rol_auditor;
GO
