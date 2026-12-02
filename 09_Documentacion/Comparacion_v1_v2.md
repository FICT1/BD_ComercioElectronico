# Versión 1.0 vs. Versión 2.0

| Área | Versión 1.0 | Versión 2.0 |
|---|---|---|
| Diseño | 10 tablas, PK/FK/CHECK/UNIQUE, ~2,000 registros | Igual + sinónimo a Nodo B |
| Seguridad | Sin roles definidos | 2 logins, 2 usuarios, 2 roles, mínimo privilegio |
| Respaldo | Sin estrategia | Full + diferencial + restauración probada |
| Reglas de negocio | Solo constraints | Triggers (stock, total, pagado, auditoría) y SP con validaciones |
| Automatización | Procesos manuales | Job de 4 steps con schedule y correo |
| Monitoreo | Reactivo | DMVs, bloqueos y Extended Events |
| Rendimiento | Consulta original (Table Scan) | Índice cubriente (Index Seek) — 3,144 → 32 lecturas lógicas |

Mediciones del caso de optimización (`Opt_Ventas`, 453,000 filas):

| Métrica | ANTES | DESPUÉS |
|---|---|---|
| Lecturas lógicas | 3,144 | 32 |
| CPU (ms) | 46 ms | 0 ms |
| Tiempo transcurrido (ms) | 38 ms | 2 ms |
| Operador del plan | Table Scan | Index Seek (NonClustered) |
