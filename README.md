# Proyecto Final — Equipo 19: Gestión de Comercio Electrónico
Administración y Gestión de Bases de Datos — Grupo 3 — Universidad Americana
Profesor: Jorge Reyes
Integrantes: Daris Mayorga, Daniella Rocha, Luis Aburto, Franklin Callejas

## Orden de ejecución
1. `01_Database/01_CrearBaseDatos.sql` y `02_CargaDatos.sql` → **v1.0**
2. `05_ObjetosProgramables/01..04` (funciones, vistas, SP, triggers, pruebas)
3. `02_Seguridad/01..03`
4. `03_Respaldo/01_RespaldoYRecuperacion.sql`
5. `04_Interoperabilidad/01` (Nodo B) y `02` (Nodo A)
6. `06_Automatizacion/01..03` (Database Mail, Job, fallo controlado)
7. `07_Monitoreo/01..05`
8. `08_Optimizacion/01_CasoOptimizacion.sql`
9. `09_Documentacion/` → **v2.0**

## Requisitos
SQL Server 2022/2025 (usa GENERATE_SERIES), SQL Server Agent activo, segunda instancia para el servidor enlazado.
Rutas de backup/XEvents están para Linux/Docker (`/var/opt/mssql/...`); en Windows cambiar a `C:\...`.
Cambiar credenciales de ejemplo y correo `TU_CORREO@gmail.com`.
