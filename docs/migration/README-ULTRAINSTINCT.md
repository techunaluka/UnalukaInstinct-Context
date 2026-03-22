# PROYECTO ULTRAINSTINCT — Unaluka Group ERP Migration

**Inicio:** 2026-03-21
**Objetivo:** Migrar toda la operación de Google Sheets + NocoDB a una base de datos PostgreSQL unificada con frontend custom.

---

## ESTADO ACTUAL

| Componente | Estado | Detalle |
|------------|--------|---------|
| Análisis de NocoDB | COMPLETO | 39 tablas, 113K+ registros analizados |
| Análisis de Sheets | COMPLETO | 42 archivos, 342 hojas, 212MB analizados |
| Schema SQL | CREADO | 33 tablas, 42 enums, 76 indexes en PostgreSQL 18 |
| Migración Core | 98%+ | clients, addresses, orders, order_items migrados |
| Mapping Tables | COMPLETO | division, state, barcode, migration (206K rows) |
| Migración Fase 2+ | PENDIENTE | purchases, trackings, dispatches, financiero |

### Base de Datos

```
Host:     unaluka-ultrainstinct-do-user-22892824-0.g.db.ondigitalocean.com
Port:     25060
Database: defaultdb
Schema:   erp
User:     doadmin
Engine:   PostgreSQL 18.3
```

### Tablas Migradas

| Tabla | Rows | % vs Fuente |
|-------|------|-------------|
| erp.clients | 19,491 | 99.9% |
| erp.addresses | 7,056 | 99.9% |
| erp.orders | 24,845 | 99.7% |
| erp.order_items | 30,600 | 98.7% |
| erp.legal_entities | 4 | 100% (seed) |
| erp.sales_channels | 20 | 33% (seed parcial) |
| + 4 mapping tables | 206,763 | 100% |
| + 27 tablas vacías | 0 | Estructura lista |

---

## DOCUMENTOS DEL PROYECTO

### 1. Análisis Inicial

| Documento | Contenido |
|-----------|-----------|
| [ANALISIS-NOCODB-MIGRACION-2026-03-21.md](./ANALISIS-NOCODB-MIGRACION-2026-03-21.md) | Análisis profundo de NocoDB: 39 tablas, 181 campos en Items Status, diagnóstico de calidad de datos (52 fantasmas, 78% sin categoría, 21K en estado incorrecto), flujo real de operación reconstruido, propuesta de 8 tablas core |
| [ANALISIS-SHEETS-PROCESOS-COMPLETO.md](./ANALISIS-SHEETS-PROCESOS-COMPLETO.md) | Análisis de 42 archivos Excel (342 hojas, 212MB): mapeo de todos los procesos (compras, logística, envíos, incidencias, financiero, RRHH), identificadores clave (UP, Código de Compra, SKU, ASIN, WHR), propuesta de 26 tablas |

### 2. Propuesta de Reestructuración

| Documento | Contenido |
|-----------|-----------|
| [PROPUESTA-REESTRUCTURACION-NOCODB.md](./PROPUESTA-REESTRUCTURACION-NOCODB.md) | Modelo ER completo con 8 tablas core: definición de campos, tipos, relaciones, lógica de estados, transiciones, validaciones. Arquitectura frontend (NocoDB como backend MySQL). Plan de ejecución en 4 fases |
| [SCHEMA-SQL-UNALUKA.md](./SCHEMA-SQL-UNALUKA.md) | Schema SQL completo para PostgreSQL: 33 tablas en 8 bloques (Core, Producto, Financiero, Logística, Operaciones, Comercial, RRHH, Sistema), 42 enums, vista maestra, seed data |

### 3. Configuración UAT

| Documento | Contenido |
|-----------|-----------|
| [MAPEO-UAT-NOCODB.md](./MAPEO-UAT-NOCODB.md) | Mapeo PROD vs UAT de NocoDB: 39 tablas con Table IDs para ambos ambientes, acceso API REST/MCP/PostgreSQL, configuración del backend NestJS, env vars para .env |

### 4. Migración de Datos

| Documento | Contenido |
|-----------|-----------|
| [RESUMEN-DB-CREACION.md](./RESUMEN-DB-CREACION.md) | Resultado de creación del schema: 34 tablas, 42 enums, 76 indexes, 28 FKs. Mapeo completo de TODAS las hojas Excel a tablas DB. Observaciones de migración (IDs, categorías, estados, barcodes) |
| [RESUMEN-PREPARACION-MIGRACION.md](./RESUMEN-PREPARACION-MIGRACION.md) | 4 mapping tables completadas: division (31K clasificados al 99.3%), state (80% corregidos), barcode (5,824 EAN rescatados, 2,988 sci-notation decodificados), migration (113K IDs mapeados) |
| [REPORTE-MIGRACION-FINAL.md](./REPORTE-MIGRACION-FINAL.md) | Estado final de migración core: 4 tablas al 98-99%. Hallazgos de 4 agentes: 19,764 orders sin company (backfill pendiente), Excel vs NocoDB son fuentes paralelas no reconciliadas, schema auditado (21 dupes eliminados, 5 constraints agregados) |

### 5. Scripts de Migración

| Archivo | Propósito |
|---------|-----------|
| [schema/000-create-schema.sql](./schema/000-create-schema.sql) | Script SQL completo para crear el schema desde cero |
| [schema/migrate_clients.py](./schema/migrate_clients.py) | Migración de clients + addresses |
| [schema/migrate_orders_fast.py](./schema/migrate_orders_fast.py) | Migración de orders (batch insert) |
| [schema/migrate_items.py](./schema/migrate_items.py) | Migración de order_items con mapping tables |
| [schema/migrate_full.py](./schema/migrate_full.py) | Script completo de migración (4 tablas) |

---

## HALLAZGOS CLAVE

### 1. NocoDB es un monolito de 181 columnas
La tabla `ERP - Items Status` mezcla 6 procesos (venta, compra, seguimiento, embarque, almacén, estado) en una sola fila. Se partió en: `order_items` + `purchases` + `trackings`.

### 2. Excel y NocoDB son fuentes paralelas no reconciliadas
Los Códigos de Compra del Excel (KFLEEE) son DIFERENTES a los de NocoDB. Los dos sistemas trackean productos DIFERENTES para los mismos pedidos UP. Se necesita tabla de mapping para cruzarlos.

### 3. 80% de estados estaban incorrectos en NocoDB
21,120 items tenían estado "Comprado" cuando las fechas mostraban "Compra Confirmada". El bot de Ernesto no propagaba los cambios. Se corrigió con `state_mapping`.

### 4. 78% de items no tenían categoría
Se clasificaron 30,785 de 31,007 items usando la fórmula de Sebas + keyword matching: Beauty 74.6%, Lifestyle 15.6%, Tech 9.1%.

### 5. Barcodes contaminados
2,988 barcodes en notación científica decodificados. 167 ASINs separados. 25 SKUs removidos del campo barcode. 40 "false" nullificados.

### 6. 4 entidades legales manejan el grupo
LUKEAR SAC (Unaluka Global), SALTALTO SAC (Aztra), OLIND SAC (Unaluka.com), BENGA SAC (Grupo Unaluka). 19,764 orders necesitan backfill del company.

---

## PROXIMOS PASOS (para la siguiente sesión)

### Prioridad 0: Fixes inmediatos
- [ ] Backfill orders.company (19,764 NULLs → mapping de entidades legales)
- [ ] Migrar los 77 orders faltantes
- [ ] Completar sales_channels (40 canales adicionales)

### Prioridad 1: Tablas de Supply Chain
- [ ] purchases (~35,000 rows desde Items Status campos 📌)
- [ ] shipments (~500 desde Shipment Control)
- [ ] warehouse_receipts (~21,000 desde WHR)
- [ ] trackings (~30,840 desde Item Seguimiento)

### Prioridad 2: Despacho + Operaciones
- [ ] dispatches (~12,765 desde Envios)
- [ ] dispatch_items
- [ ] consignees (~5,465)
- [ ] incidents (~1,098)

### Prioridad 3: Financiero
- [ ] payments, invoices, cashflow, reconciliaciones, tarjetas de crédito

### Prioridad 4: Producto + Comercial + RRHH
- [ ] sku_master, categories, pricing_rules, metas, empleados

### Prioridad 5: Frontend
- [ ] Conectar NestJS backend a nueva DB PostgreSQL
- [ ] Crear módulos: Ventas, Compras, Seguimiento, Despacho, Dashboard
- [ ] Migrar operación de NocoDB UI a frontend custom

---

## CREDENCIALES

### Nueva DB (ERP)
```
Host: unaluka-ultrainstinct-do-user-22892824-0.g.db.ondigitalocean.com
Port: 25060 | DB: defaultdb | Schema: erp
User: doadmin | SSL: require
```

### NocoDB PostgreSQL (fuente — read only)
```
Host: db-postgresql-nyc1-64435-do-user-22892824-0.m.db.ondigitalocean.com
Port: 25060 | DB: prod_apps_nocodb
User: doadmin | SSL: require
Prefix PROD: nc_supm__ | Prefix UAT: nc_q6om__
```

### NocoDB API
```
URL: https://apps.unalukaglobal.com
Token: xc-token header
Base PROD: podmxx7udodcg7b
Base UAT: p56v90ntxbbvpih
```

---

## CONTEXTO TECNICO

### Stack actual
- Frontend: React 18 + TS + Vite + Chakra UI (apps-unaluka, port 5173)
- Backend: NestJS 10 + TypeORM + MySQL 8 (apis-unalukaglobal, port 30003)
- Auth: React + Google OAuth (auth-unaluka, port 4200)
- ERP Bridge: FastAPI + SQLAlchemy (erp-integrations, port 8000)
- DB antigua: NocoDB sobre PostgreSQL (DigitalOcean)
- DB nueva: PostgreSQL 18.3 (DigitalOcean — este proyecto)

### Fuentes de datos analizadas
- 39 tablas NocoDB (113K+ registros)
- 42 archivos Excel / Google Sheets (342 hojas, 212MB)
- Transcript de reunión interna (103 min)
- Shopify stores (Unaluka, Aztra)
- NocoDB MCP servers (PROD + UAT)

---

*Proyecto iniciado 2026-03-21. Última actualización: 2026-03-22.*
