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

## Requisitos y notas de ejecución (Windows / SQL Server 2025)
- SQL Server 2022/2025 (usa `GENERATE_SERIES`) y SQL Server Agent activo (`SQLAgent$MSSQLSERVER02`).
- Las rutas de respaldo y Extended Events ya están configuradas para Windows (`C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER02\MSSQL\Backup\` y `...\Log\`).
- `06_Automatizacion/01_DatabaseMail.sql`: configurado para `luisfoto87@gmail.com`; colocar una **Contraseña de Aplicación** de Google (16 caracteres) localmente antes de ejecutarlo (no subir contraseñas reales al repositorio).
- `04_Interoperabilidad/02_NodoA_ServidorEnlazadoSinonimo.sql`: configurado para pruebas locales (`lpc:.\MSSQLSERVER02`); si se usa otro equipo o contenedor como Nodo B, ajustar `@datasrc` a `IP,puerto` con TCP/IP habilitado.

## Flujo de trabajo en Git
- Rama principal: `main` (etiquetas `v1.0` y `v2.0`).
- Ramas por integrante (ej. `luis-aburto`) integradas a `main` mediante merge.
