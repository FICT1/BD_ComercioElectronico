#!/bin/bash
# Ejecutar en la raíz de ProyectoFinal. Crea commits por etapa y etiquetas v1.0 / v2.0.
git init
git add 01_Database README.md && git commit -m "feat: crea base de datos y carga inicial (v1.0)"
git tag v1.0
git add 05_ObjetosProgramables && git commit -m "feat: funciones, vistas, procedimientos y triggers"
git add 02_Seguridad && git commit -m "feat: logins, usuarios, roles y permisos"
git add 03_Respaldo && git commit -m "feat: respaldo y recuperación"
git add 04_Interoperabilidad && git commit -m "feat: servidor enlazado y sinónimo"
git add 06_Automatizacion && git commit -m "feat: job, database mail y diagnóstico de fallo"
git add 07_Monitoreo && git commit -m "feat: monitoreo, concurrencia y extended events"
git add 08_Optimizacion && git commit -m "perf: optimización con índices y evidencia"
git add 09_Documentacion CHANGELOG.md 10_git_commits.sh && git commit -m "docs: catálogo, diccionario, comparación v1 vs v2"
git tag v2.0
