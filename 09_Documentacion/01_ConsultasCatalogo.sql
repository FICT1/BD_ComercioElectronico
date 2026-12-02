/* Documentación técnica con consultas al catálogo del sistema */
USE ComercioElectronicoDB;
GO
-- Tablas
SELECT s.name AS Esquema, t.name AS Tabla, SUM(p.rows) AS Filas
FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id
JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1) GROUP BY s.name, t.name ORDER BY t.name;
-- Columnas y tipos de datos
SELECT t.name AS Tabla, c.column_id, c.name AS Columna, ty.name AS Tipo, c.max_length, c.precision, c.scale,
       c.is_nullable, c.is_identity, c.is_computed
FROM sys.tables t JOIN sys.columns c ON c.object_id = t.object_id JOIN sys.types ty ON ty.user_type_id = c.user_type_id
ORDER BY t.name, c.column_id;
-- Claves primarias y únicas
SELECT t.name AS Tabla, kc.name AS Restriccion, kc.type_desc AS Tipo, STRING_AGG(c.name, ', ') AS Columnas
FROM sys.key_constraints kc JOIN sys.tables t ON t.object_id = kc.parent_object_id
JOIN sys.index_columns ic ON ic.object_id = kc.parent_object_id AND ic.index_id = kc.unique_index_id
JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
GROUP BY t.name, kc.name, kc.type_desc ORDER BY t.name;
-- Relaciones (claves foráneas)
SELECT fk.name AS FK, OBJECT_NAME(fk.parent_object_id) AS TablaHija, cp.name AS ColumnaHija,
       OBJECT_NAME(fk.referenced_object_id) AS TablaPadre, cr.name AS ColumnaPadre
FROM sys.foreign_keys fk JOIN sys.foreign_key_columns fkc ON fkc.constraint_object_id = fk.object_id
JOIN sys.columns cp ON cp.object_id = fkc.parent_object_id AND cp.column_id = fkc.parent_column_id
JOIN sys.columns cr ON cr.object_id = fkc.referenced_object_id AND cr.column_id = fkc.referenced_column_id ORDER BY 2;
-- Restricciones CHECK
SELECT OBJECT_NAME(parent_object_id) AS Tabla, name AS CHECK_, definition FROM sys.check_constraints ORDER BY 1;
-- Vistas
SELECT name AS Vista, create_date FROM sys.views;
-- Funciones, procedimientos y tipos
SELECT name AS Objeto, type_desc AS Tipo FROM sys.objects WHERE type IN ('FN','IF','TF','P') AND is_ms_shipped = 0 ORDER BY type_desc, name;
-- Triggers
SELECT tr.name AS Trigger_, OBJECT_NAME(tr.parent_id) AS Tabla, te.type_desc AS Evento, tr.is_disabled
FROM sys.triggers tr JOIN sys.trigger_events te ON te.object_id = tr.object_id ORDER BY 2;
-- Índices
SELECT t.name AS Tabla, i.name AS Indice, i.type_desc AS Tipo, i.is_unique, i.is_primary_key,
       STRING_AGG(CASE WHEN ic.is_included_column = 0 THEN c.name END, ', ') AS ColumnasClave,
       STRING_AGG(CASE WHEN ic.is_included_column = 1 THEN c.name END, ', ') AS ColumnasIncluidas
FROM sys.indexes i JOIN sys.tables t ON t.object_id = i.object_id
JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
WHERE i.type > 0 GROUP BY t.name, i.name, i.type_desc, i.is_unique, i.is_primary_key ORDER BY t.name;
-- Sinónimos
SELECT name, base_object_name FROM sys.synonyms;
GO
