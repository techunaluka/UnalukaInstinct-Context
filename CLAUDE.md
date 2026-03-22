# UnalukaInstinct — Contexto de Auditoría

## Propósito de este Repo
Repositorio de contexto para auditar la migración de datos 2026 de Unaluka Group ERP.
La data fue migrada desde **Excel** (fuente primaria) y **NocoDB** (complementaria) hacia **PostgreSQL 18**.

---

## Arquitectura del Ecosistema

| App | Stack | Path | Propósito |
|-----|-------|------|-----------|
| **ERP DB (PostgreSQL 18)** | Schema `erp`, 38 tablas | DigitalOcean Managed | **DB DESTINO** — toda la data migrada está aquí |
| **NocoDB** | PostgreSQL backend | DigitalOcean Managed | **Fuente secundaria** — frontend operativo actual |
| **Excel/Sheets** | 24+ archivos, 342+ hojas | `C:\DevUnaluka\Excels procesos\` | **Fuente primaria** — data histórica y operativa |
| apis-unalukaglobal | NestJS 10 + TypeORM + MySQL 8 | `C:\DevUnaluka\apis-unalukaglobal` | Backend actual (cotizador, Agent Deals) |
| erp-backend | NestJS 10 + TypeORM + PG 18 | `C:\DevUnaluka\erp-backend` | Backend ERP nuevo (en desarrollo) |
| apps-unaluka | React 18 + Vite + Chakra UI | `C:\DevUnaluka\apps-unaluka` | Frontend dashboard |

---

## Conexiones de Base de Datos

### ERP PostgreSQL (DESTINO — data migrada aquí)
```
Host:     unaluka-ultrainstinct-do-user-22892824-0.g.db.ondigitalocean.com
Port:     25060
Database: defaultdb
Schema:   erp
User:     doadmin
Password: ${ERP_PG_PASSWORD}
SSL:      require
```

### NocoDB PostgreSQL (FUENTE — read only para auditoría)
```
Host:     db-postgresql-nyc1-64435-do-user-22892824-0.m.db.ondigitalocean.com
Port:     25060
Database: prod_apps_nocodb
User:     doadmin
Password: ${NOCODB_PG_PASSWORD}
SSL:      require
Prefix:   nc_supm__ (tablas PROD)
```

### NocoDB API REST
```
URL:      https://apps.unalukaglobal.com
Token:    ${NOCODB_API_KEY} (header: xc-token)
Base ID:  podmxx7udodcg7b
```

### Shopify Stores (para validar órdenes)
```
# Unaluka.com
Domain: unaluka.myshopify.com
Token:  ${SHOPIFY_UNALUKA_TOKEN}
API:    2024-01

# Aztra
Domain: gp7qnc-0e.myshopify.com
Token:  ${SHOPIFY_AZTRA_TOKEN}
API:    2024-01

# Ikigai
Domain: ikigai-tienda-1.myshopify.com
Token:  ${SHOPIFY_IKIGAI_TOKEN} (verificar token completo con JP)
API:    2024-01
```

---

## Estado de la Migración (2026-03-22)

### Resumen
- **61,691 rows** en 25 tablas pobladas
- **13/13 FK integrity checks PASS** — 0 orphans
- **Fuentes:** Excel (S1-S4) + NocoDB (N1-N3) en 7 sesiones
- **Solo data 2026** (filtrada por Fecha ingreso >= 2026-01-01)

### Tablas con data

| Tabla | Rows | Fuente |
|-------|------|--------|
| orders | 3,747 | Excel 2,579 + NocoDB 1,168 |
| order_items | 4,452 | Excel 2,974 + NocoDB 1,478 |
| payments | 409 | NocoDB (Excel no tenía 2026) |
| clients | 2,404 | Excel 2,262 + NocoDB 142 |
| addresses | 2,172 | Excel 2,137 + NocoDB 35 |
| trackings | 3,904 | Excel 2,961 + enriched |
| audit_log | 20,260 | Excel TimeStamp |
| invoices | 5,043 | Excel Facturas Q1 |
| cashflow_entries | 3,507 | Excel Cashflow 2026 |
| bank_reconciliations | 3,802 | Excel 4 Conciliaciones |
| courier_settlements | 1,282 | Excel Liquidacion 2026 |
| dispatches | 1,157 | Excel Envios |
| dispatch_items | 1,413 | Excel Envios |
| traveler_payments | 471 | Excel Shipment Control |
| + 11 tablas más | ~2,688 | Seed + soporte |

### Order Number Formats
- **UP1####** (ej: UP16789) — órdenes migradas de Excel (Status Internacional)
- **UP10#####** (ej: UP1025780) — órdenes migradas de NocoDB (post-cutoff Mar 10+)
- **AZ#####** (ej: AZ02068) — órdenes Aztra stock de Excel
- **ST#####** (ej: ST00211) — órdenes stock sintéticas de Excel
- Las NocoDB orders tienen `NOCO:` en el campo notes_admin

### Data Quality Issues conocidos (de la auditoría)
1. 10 reference_codes duplicados en order_items (esperado, no constraint)
2. 402 payments sin order_id (NocoDB payments no linkeados a orders migrados)
3. Trackings: 2,919 sin purchase_id (purchases no migradas para esos items)
4. NocoDB orders post-Mar 10 son 1,168 (vs 695 estimadas en auditoría)
5. Algunos client names con artefactos UTF-8

---

## Qué debe auditar Sebas

### 1. Validar totales financieros
- SUM(total_sale_pen) de orders vs lo que reportan los Excel
- SUM(amount) de payments vs NocoDB
- Cashflow ingresos vs egresos cuadren con operación real

### 2. Validar completitud de órdenes
- Toda orden UP de 2026 del Excel debe existir en ERP
- Todo order_item debe tener su orden padre
- Verificar que no falten órdenes de NocoDB (post-cutoff Mar 10-22)

### 3. Validar integridad de items
- Cada item debe tener: producto, status válido, orden vinculada
- Items con multi-SKU fueron expandidos — verificar que los totales cuadren
- 143 items sin SKU — son legítimos (pipeline temprano) o errores?

### 4. Cruzar con Shopify
- Órdenes con shopify_order → validar que existen en Shopify API
- Totales de Shopify vs totales en ERP

### 5. Verificar canales de venta y empresas
- Toda orden debe tener company válida
- Canal de venta debe existir en sales_channels
- Distribution: ~35% Unaluka.com, ~33% Unaluka Global, ~31% Aztra

### 6. Spot checks manuales
- Tomar 20 órdenes random, verificar en Excel/NocoDB original que la data coincide
- Verificar que las direcciones están completas (dept, prov, dist)
- Verificar que los DNI son válidos

---

## Documentación disponible en este repo

| Archivo | Contenido |
|---------|-----------|
| `docs/migration/ROADMAP-MIGRACION-2026.md` | Plan de migración Excel |
| `docs/migration/TASKS.md` | 29 tasks Excel completadas |
| `docs/migration/TASKS-NOCODB-MIGRACION.md` | 14 tasks NocoDB completadas |
| `docs/migration/REPORTE-MIGRACION-COMPLETA-2026.md` | Reporte final |
| `docs/migration/AUDITORIA-NOCODB-2026-03-22.md` | Auditoría NocoDB |
| `docs/schema/SCHEMA-SQL-UNALUKA.md` | Schema completo (34 tablas) |
| `docs/schema/000-create-schema.sql` | SQL de creación |
| `docs/erp-backend/PROJECT-ROADMAP.md` | Roadmap del ERP backend |
| `.claude/settings.json` | Permisos y MCP servers |
| `.claude/skills/data-audit/` | Skills de auditoría |
