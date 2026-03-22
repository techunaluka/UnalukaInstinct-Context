---
name: data-audit
description: Audit migrated ERP data by connecting to PostgreSQL, NocoDB, Shopify, and Excel sources. Use for validating row counts, FK integrity, financial totals, cross-source consistency, and detecting anomalies.
---

# Data Audit Skill — UnalukaInstinct ERP

## When to Use
- User asks to validate, audit, verify, or cross-check migrated data
- User asks about row counts, totals, orphans, duplicates
- User asks to compare data between Excel, NocoDB, Shopify, and ERP PostgreSQL

## Connections

### ERP PostgreSQL (destino — data migrada)
```python
import psycopg2
erp = psycopg2.connect(
    host='unaluka-ultrainstinct-do-user-22892824-0.g.db.ondigitalocean.com',
    port=25060, dbname='defaultdb', user='doadmin',
    password='${ERP_PG_PASSWORD}',
    sslmode='require', options='-c search_path=erp'
)
```

### NocoDB PostgreSQL (fuente — read only)
```python
noco = psycopg2.connect(
    host='db-postgresql-nyc1-64435-do-user-22892824-0.m.db.ondigitalocean.com',
    port=25060, dbname='prod_apps_nocodb', user='doadmin',
    password='${NOCODB_PG_PASSWORD}', sslmode='require'
)
# Tables: "nc_supm__ERP - Ordenes", "nc_supm__ERP - Items Status", etc.
```

### Shopify API
```python
import requests
stores = {
    'unaluka': {'domain': 'unaluka.myshopify.com', 'token': '${SHOPIFY_UNALUKA_TOKEN}'},
    'aztra': {'domain': 'gp7qnc-0e.myshopify.com', 'token': '${SHOPIFY_AZTRA_TOKEN}'},
}
def shopify_get(store, endpoint):
    s = stores[store]
    return requests.get(
        f"https://{s['domain']}/admin/api/2024-01/{endpoint}",
        headers={'X-Shopify-Access-Token': s['token']}
    ).json()
```

### Excel (openpyxl)
```python
import openpyxl
# Excel files are in the repo under excels/ directory
# Key file: excels/Segundo corte/Status Internacional 2025.xlsx
```

## Audit Queries

### Quick Health Check
```sql
-- Row counts
SELECT tablename FROM pg_tables WHERE schemaname='erp' ORDER BY tablename;

-- FK integrity (run for each relationship)
SELECT count(*) FROM erp.order_items oi
LEFT JOIN erp.orders o ON oi.order_id=o.id WHERE o.id IS NULL;

-- Financial totals
SELECT sum(total_sale_pen) FROM erp.orders;
SELECT sum(amount) FROM erp.payments;
```

### Source Identification
```sql
-- Excel vs NocoDB orders
SELECT
    CASE WHEN notes_admin LIKE '%NOCO:%' THEN 'NocoDB' ELSE 'Excel' END as source,
    count(*), sum(total_sale_pen)
FROM erp.orders GROUP BY 1;
```

### Cross-Validation with NocoDB
```sql
-- Compare order counts
SELECT count(*) FROM erp.orders;  -- ERP
SELECT count(*) FROM "nc_supm__ERP - Ordenes"
WHERE "Fecha_Ingreso_Pedido_Status" >= '2026-01-01';  -- NocoDB 2026
```

## Key Facts for Auditing
- Orders from Excel use UP1#### format (e.g., UP16789)
- Orders from NocoDB use UP10##### format (e.g., UP1025780)
- NocoDB orders have "NOCO:" prefix in notes_admin field
- 402 payments have order_id=NULL (NocoDB payments not linked to migrated orders)
- 2,919 trackings have purchase_id=NULL (purchases not yet migrated for those items)
- order_number column was changed from GENERATED to regular VARCHAR during migration
- Only 2026 data was migrated (filtered by Fecha ingreso >= 2026-01-01)
- 2,790 NocoDB orders were EXCLUDED because they had Fecha_Ingreso in 2025 despite created_at in 2026
