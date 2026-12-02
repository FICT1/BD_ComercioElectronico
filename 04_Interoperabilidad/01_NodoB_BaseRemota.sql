/* PARTE A - ejecutar en el NODO B (segunda instancia o base remota) */
USE master;
GO
IF DB_ID('LogisticaDB') IS NULL CREATE DATABASE LogisticaDB;
GO
USE LogisticaDB;
GO
IF OBJECT_ID('dbo.TarifasEnvio', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.TarifasEnvio (
        Departamento NVARCHAR(60) NOT NULL PRIMARY KEY,
        CostoEnvio   DECIMAL(8,2) NOT NULL CHECK (CostoEnvio >= 0),
        DiasEntrega  INT NOT NULL
    );
    INSERT dbo.TarifasEnvio VALUES (N'Managua',3.00,1),(N'Masaya',4.00,2),(N'Granada',4.50,2),
                                   (N'León',5.50,3),(N'Carazo',4.50,2),(N'Chinandega',6.00,3);
END
GO
USE master;
IF SUSER_ID('lg_enlace') IS NULL CREATE LOGIN lg_enlace WITH PASSWORD = 'Enlace#2026!', CHECK_POLICY = ON;
GO
USE LogisticaDB;
IF DATABASE_PRINCIPAL_ID('usr_enlace') IS NULL CREATE USER usr_enlace FOR LOGIN lg_enlace;
GRANT SELECT ON dbo.TarifasEnvio TO usr_enlace;     -- mínimo privilegio: solo lectura
GO
