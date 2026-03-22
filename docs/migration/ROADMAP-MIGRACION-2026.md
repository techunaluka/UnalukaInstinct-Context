# ROADMAP DE MIGRACIÓN — Data 2026 → PostgreSQL 18

**Fecha:** 2026-03-22
**Versión:** 2.0 (optimizado para Claude Code + subagentes)
**DB:** `defaultdb` schema `erp` @ unaluka-ultrainstinct (DigitalOcean PG 18.3)
**Regla absoluta:** Excel = fuente de verdad. NocoDB = secundario solo si falta data en Excel.

---

## ARQUITECTURA DE EJECUCIÓN

```
┌─────────────────────────────────────────────────────────────────┐
│                    SESIÓN CLAUDE CODE                            │
│                                                                  │
│  FASE N:                                                         │
│    1. Leer TASKS.md → identificar batch actual                   │
│    2. Lanzar subagentes en paralelo (1 por tabla/tarea)          │
│    3. Cada subagente:                                            │
│       a) Lee Excel → DataFrame (pandas)                          │
│       b) Transforma (limpieza, mapeo, validación)                │
│       c) Genera reporte de errores                               │
│       d) Escribe a PostgreSQL via psycopg2                       │
│    4. Gate: /codex-partner valida counts + integridad             │
│    5. Marcar [x] en TASKS.md → siguiente fase                   │
│                                                                  │
│  REGLAS:                                                         │
│    - NUNCA scripts temporales en repos (usar .claude/tmp/)       │
│    - NUNCA forzar INSERT sin validar mapeo primero               │
│    - SIEMPRE verificar counts post-INSERT vs fuente              │
│    - SIEMPRE reportar errores humanos encontrados                │
│    - Cada subagente es AUTÓNOMO con su scope definido            │
└─────────────────────────────────────────────────────────────────┘
```

### Distribución por Sesión (Context Window Management)

| Sesión | Fases | Subagentes | Scope |
|--------|-------|------------|-------|
| **S1** | F0 + F1 | 4 paralelos | Wipe + Seed + Core (clients, addresses, orders, items) |
| **S2** | F2 + F3 | 3 paralelos | Purchases + Trackings + Traveler |
| **S3** | F4 + F5 | 3 paralelos | Dispatches + Financiero (payments, cashflow, courier) |
| **S4** | F6 + F7 | 3 paralelos | Soporte (incidents, reconciliaciones, requests) + Validación |

---

## INVENTARIO COMPLETO DE DATA 2026

### A. Fuentes Core (orden de importancia)

| # | Archivo | Hoja | Rows 2026 | → Tabla(s) DB | Prioridad |
|---|---------|------|-----------|---------------|-----------|
| 1 | **Segundo corte/Status Internacional 2025.xlsx** | Status2025 | **2,191** | orders, order_items, clients, addresses | P0 — MASTER |
| 2 | **Status Stock 2025.xlsx** | Stock2025 | **786** | orders, order_items, clients, addresses | P0 — STOCK |
| 3 | **Compras Internacional 2026.xlsx** | Internacional | **160** | purchases | P1 |
| 4 | **Compras Stock - Aztra 2025.xlsx** | Registro | **540** | purchases (stock) | P1 |
| 5 | **Shipment Control 2025.xlsx** | Shipment | **3,310** | trackings | P1 |
| 6 | **Shipment Control 2025.xlsx** | Traveler | **494** | traveler_payments | P2 |
| 7 | **Envios Unaluka y Aztra 2025.xlsx** | Estructura Nueva | **3,431** | dispatches, dispatch_items | P1 |
| 8 | **Segundo corte/Status Internacional 2025.xlsx** | TimeStamp | **2,333** | audit_log | P3 |

### B. Fuentes Financieras

| # | Archivo | Hoja | Rows 2026 | → Tabla DB |
|---|---------|------|-----------|------------|
| 9 | Avance de Ventas BD.xlsx | Métodos de Pago | ~7,636 total (filtrar 2026) | payments |
| 10 | **Segundo corte/Cashflow 2026.xlsx** | Data 2026 | **3,501** | cashflow_entries |
| 11 | **Segundo corte/Liquidacion Couriers 2026.xlsx** | Alexim | **1,273** | courier_settlements |
| 12 | Segundo corte/Liquidacion Couriers 2026.xlsx | Pagos Impuestos | **16** | customs_holds |
| 13 | Segundo corte/Liquidacion Couriers 2026.xlsx | EmbarquesData | **1,408** | (enriquecer trackings) |
| 14 | **Segundo corte/Conciliaciones Lukear 2026.xlsx** | ~6 bank sheets | **~2,122** | bank_reconciliations |
| 15 | **Segundo corte/Conciliaciones Saltalto 2026.xlsx** | ~3 bank sheets | **~3,063** | bank_reconciliations |
| 16 | **Segundo corte/Conciliaciones Olind 2026.xlsx** | ~6 bank sheets | **~6,619** | bank_reconciliations |
| 17 | **Segundo corte/Conciliaciones Benga 2026.xlsx** | ~2 bank sheets | **~896** | bank_reconciliations |
| 18 | Segundo corte/Facturas consolidadas.xlsx | 2026 + 2026-Q1 | ~7,628 | invoices (fechas como texto) |

### C. Fuentes de Soporte

| # | Archivo | Hoja | Rows 2026 | → Tabla DB |
|---|---------|------|-----------|------------|
| 19 | Incidencias Grupo Unaluka.xlsx | Reclamos + MATRIZ2 | **~393** | incidents |
| 20 | Compras Stock - Aztra 2025.xlsx | Solicitud | **48** | stock_requests |
| 21 | Segundo corte/Solicitud Reembolso Cliente.xlsx | Respuestas | **71** | payment_requests (tipo REC) |
| 22 | Segundo corte/Solicitud Reembolso Personal.xlsx | Respuestas | **26** | payment_requests (tipo REP) |
| 23 | Segundo corte/Solicitud Pagos Varios.xlsx | Respuestas | **117** | payment_requests (tipo VAR) |
| 24 | Segundo corte/Resumen de Tardanzas.xlsx | Marcaciones 2026 | **2,624** | attendance_logs |
| 25 | Segundo corte/Resumen de Tardanzas.xlsx | Luker@s | **997** | employees |
| 26 | Segundo corte/Envíos MKP.xlsx | Envios | ~1,020 (filtrar 2026) | dispatches (MKP) |

### D. Tablas Seed (sin filtro de fecha)

| # | Archivo | Hoja | Rows | → Tabla DB |
|---|---------|------|------|------------|
| 27 | **sale.channel.xlsx** | Sheet1 | **55** | sales_channels |
| 28 | Avance de Ventas BD.xlsx | Canales de venta | **59** | sales_channels (merge con #27) |
| 29 | **Categorías finales 2026.xlsx** | Categorías | **2,003** | categories |
| 30 | Shipment Control 2025.xlsx | ConsignatariosUL + Aztra | **~5,465** | consignees |
| 31 | Hardcoded | — | **4** | legal_entities (ya existe) |

---

## MAPEO COLUMNA POR COLUMNA

### Status Internacional → 6 tablas (MASTER)

**Archivo:** `Segundo corte/Status Internacional 2025.xlsx` → Hoja `Status2025`
**Filtro:** Col 2 (Fecha ingreso de pedido) >= 2026-01-01
**Total 2026:** 2,191 filas | 100 columnas | Row 3 = headers, Row 4+ = data

#### → erp.clients (dedup por DNI)

| Excel Col | Header | → DB Column | Transformación |
|-----------|--------|-------------|----------------|
| 16 | DNI | document_number | Pad 0s a 8 dígitos, strip spaces |
| 17 | Cliente | full_name → split first_name/last_name | Parsear "APELLIDO, NOMBRE" o "NOMBRE APELLIDO" |
| 18 | Email | email | lowercase, trim, NULL si inválido |
| 19 | Celular | phone | Solo dígitos, +51 si 9 dígitos |
| — | — | document_type | Inferir: 8 dig=DNI, 9=CE, 11=RUC, otro=Pasaporte |
| 95 | Frecuencia de compra dias | purchase_frequency_days | INT directo |
| 96 | Última compra dias | last_purchase_days | INT directo |

**Dedup:** GROUP BY (document_type, document_number), tomar registro más reciente por fecha ingreso.

#### → erp.addresses (dedup por client + dirección)

| Excel Col | Header | → DB Column | Transformación |
|-----------|--------|-------------|----------------|
| 20 | Departamento | department | Title case, NULL si 'false' |
| 21 | Provincia | province | Title case |
| 22 | Distrito | district | Title case |
| 23 | Dirección / Referencia | address + reference | Split por " / " o "Ref:" |
| — | — | client_id | Lookup por DNI |

**Dedup:** Por client_id + hash(department+province+district+address).

#### → erp.orders (dedup por UP#)

| Excel Col | Header | → DB Column | Transformación |
|-----------|--------|-------------|----------------|
| 3 | Nro de Pedido | order_number (GENERATED) | Extraer número: UP15983 → id = 15983-1000000 = **preservar en migration** |
| 2 | Fecha ingreso de pedido | created_at | datetime directo |
| 1 | Empresa | company + legal_entity_id | Mapear: "Unaluka Global"→1, "Aztra"→2, "Unaluka.com"→3 |
| 9 | Vendedor | seller | Directo (UL5, UL13, etc.) |
| 27 | Canal de Venta | sales_channel | Validar existe en sales_channels |
| 28 | Canal de Publicidad | ad_channel | Directo |
| 29 | Campaña | campaign | Directo |
| 30 | Tipo de Venta | sale_type | Mapear a enum: Internacional/Stock/Local |
| 56 | Método de Pago | payment_method | Directo |
| 57 | Adelanto | advance_payment | DECIMAL, NULL si vacío |
| 58 | Restante | remaining_payment | DECIMAL |
| 59 | Envío | shipping_cost | DECIMAL |
| 60 | Total Soles | total_sale_pen | SUM por grupo UP# |
| 62 | Total Dólares | total_sale_usd | SUM si existe |
| 14 | Factura | document_type | Mapear: "Ticket"→Ticket, etc. |
| 25 | RUC | ruc | Directo |
| 26 | Razón Social | business_name | Directo |
| 51 | Días Pactados Hábiles | promised_business_days | INT |
| 52 | Fecha Límite | deadline_date | DATE |
| 53 | Nueva Fecha Límite | new_deadline_date | DATE |
| 55 | Fecha de Entrega | delivery_date | DATETIME |
| 70 | Comentario Comercial | notes_commercial | TEXT |
| 71 | Comentario Logistica | notes_logistics | TEXT |
| 72 | Motivos de Cancelación | notes_cancellation | TEXT |
| 74 | Comentario Admin | notes_admin | TEXT |
| 75 | Horario Pedido | order_time | Directo |
| 77 | Postventa | post_sale_status | Directo |
| 31 | Cupón | coupon | Directo |
| 32 | Pauta/Influencer | influencer | Directo |
| 6 | Nro de orden de MKP | mkp_order_number | Directo |
| 97 | Pago MKP | mkp_payment | DECIMAL |
| 85 | Cancelado | → order_status | Si contiene "Cancelado" → Cancelada |
| — | — | order_status | Calcular: peor estado de items del pedido |
| — | — | client_id | Lookup por DNI |
| — | — | address_id | Lookup por client + dirección |

**Dedup:** GROUP BY Nro de Pedido. Tomar valores del primer ítem para campos de orden.

#### → erp.order_items (1 fila = 1 ítem)

| Excel Col | Header | → DB Column | Transformación |
|-----------|--------|-------------|----------------|
| 4 | Código de Compra | reference_code | Directo (6-char alpha) |
| 8 | SKU | sku | Directo, NULL si vacío |
| 7 | SKU de MKP | sku_mkp | Directo (ASIN) |
| 37 | Producto | product_name | Directo |
| 38 | Descripción | description | Directo |
| 39 | Qty | quantity | float→int, default 1 si NULL/0 |
| 41 | Costo solo producto $ | unit_cost_quoted_usd | DECIMAL |
| 42 | Taxes $ | taxes_usd | DECIMAL |
| 43 | Envío $ | shipping_usd | DECIMAL |
| 44 | Costo Total Unit $ | unit_cost_total_usd | DECIMAL |
| 45 | Costo Total $ x QTY | total_cost_quoted_usd | DECIMAL |
| 60 | Total Soles | sale_price_pen | DECIMAL |
| 89 | Sin IGV | sale_price_no_igv | DECIMAL |
| 90 | TC | exchange_rate | DECIMAL |
| 33-36 | Cat 1-4 | category_1-4 | Directo |
| — | Cat 1 | division | Mapear via categories table |
| 46 | Tipo de envío | shipping_type | Directo |
| 47 | Peso KG | weight_kg | DECIMAL |
| 48 | Impuestos en Perú | peru_taxes | DECIMAL |
| 49 | Costo gastos operativos | operational_costs | DECIMAL |
| 50 | Margen Cotizado | quoted_margin | DECIMAL |
| 61 | PRECIO_PRODUCTO | → sale_price_pen (si vacío usar col 60) | DECIMAL |
| 64 | COSTO_PRODUCTO | product_cost_pen | DECIMAL |
| 65 | COSTO_IMPORTACION | import_cost_pen | DECIMAL |
| 66 | OTROS_GASTOS | other_costs_pen | DECIMAL |
| 67 | Margen | actual_margin_pen | DECIMAL |
| 68 | Margen % | actual_margin_pct | DECIMAL |
| 91 | Margen Esperado | expected_margin | DECIMAL |
| 63 | Costo C2025 | cost_c2025_pen | DECIMAL |
| 5 | Estado | status | Mapear a item_status enum (ver tabla abajo) |
| 85 | Cancelado | cancelled | true si contiene "Cancelado" |
| 72 | Motivos de Cancelación | cancellation_reason | Mapear a enum |
| 78 | ASIN Amazon | asin | Directo |
| 40 | Link producto | product_link | URL directo |
| 84 | Tracking | tracking_code | Directo |
| 76 | Tienda | store_name | NULL si "#N/A" |
| 30 | Tipo de Venta | purchase_type | Mapear: Internacional/Stock/Local |
| 46 | Tipo de envío | transport_type | Si "Viajero"→Viajero, else→Courier |
| 69 | Días en Almacén | warehouse_days | INT |
| — | — | order_id | Lookup por Nro de Pedido |

**Mapeo de Estados:**

| Excel "Estado" | → item_status enum |
|----------------|-------------------|
| Validación de Pago | Validacion de Pago |
| Pendiente Compra | Pendiente Compra |
| Comprado | Comprado |
| Recompra | Pendiente Recompra |
| Compra Confirmada | Compra Confirmada |
| Almacen Extranjero | Almacen Extranjero |
| En tránsito / En transito | En transito |
| Canal Rojo | Canal Rojo |
| Almacen Parcial | Almacen Parcial |
| Almacen Nacional | Almacen Nacional |
| En coordinación / En coordinacion | En coordinacion |
| Validación Restante / Validacion Restante | Validacion Restante |
| Facturado | Facturado |
| Pendiente Despacho | Pendiente Despacho |
| En ruta | En ruta |
| Completado | Completado |
| Cancelado | Cancelado |
| Devuelto | Devuelto |
| Observación / Observacion | Observacion |
| NULL/vacío | Validacion de Pago (default) |

### Status Stock → Mismas 4 tablas (STOCK orders)

**Archivo:** `Status Stock 2025.xlsx` → Hoja `Stock2025`
**Filtro:** Col "Fecha" >= 2026-01-01
**Total 2026:** 786 filas

Estructura similar a Status Internacional pero con columnas diferentes. El subagente debe leer headers, mapear y adaptar. Campos clave:
- "Codigo de Orden" (no "Nro de Pedido")
- "Empresa" = Aztra para mayoría
- sale_type = 'Stock' siempre
- Sin columnas de compra/tracking internacional (son stock)

---

## DETECCIÓN DE ERRORES HUMANOS (20 reglas)

| # | Error | Detección | Acción | Severidad |
|---|-------|-----------|--------|-----------|
| E1 | DNI inválido | len!=8 para DNI, no numérico | Flag + migrar | MEDIA |
| E2 | Departamento = 'false' | exact match | → NULL | BAJA |
| E3 | Precio negativo | amount < 0 | Reportar + ABS | MEDIA |
| E4 | Código Compra duplicado en distintos UP | GROUP BY código HAVING count(distinct UP) > 1 | **GRAVE** — investigar | ALTA |
| E5 | UP# formato inválido | no match `^(UP\|AZ\|UL)\d+$` | Reportar | ALTA |
| E6 | Estado vacío | col 5 = NULL | → 'Validacion de Pago' | MEDIA |
| E7 | #N/A en campos | literal "#N/A" | → NULL | BAJA |
| E8 | Cantidad = 0 o NULL | qty == 0 or NULL | → 1 | BAJA |
| E9 | Total=0 con estado avanzado | total=0 AND status ∈ {Completado, En ruta} | Reportar dato faltante | MEDIA |
| E10 | Canal venta no existe | canal not in sales_channels | Reportar + crear | MEDIA |
| E11 | Empresa vacía | col 1 = NULL | Inferir del canal (UL→Unaluka, AZ→Aztra) | MEDIA |
| E12 | Email inválido | no contiene @ | → NULL | BAJA |
| E13 | Fecha futura | date > today | Reportar sospechoso | BAJA |
| E14 | Teléfono con letras | contains alpha | Strip, dejar solo dígitos | BAJA |
| E15 | Margen > 100% o < -100% | out of range | Reportar cálculo erróneo | BAJA |
| E16 | Barcode notación científica | `\d+\.?\d*[eE]\+?\d+` | Decodificar a entero | MEDIA |
| E17 | SKU en campo barcode | starts with UG/UL/AZ/UD | Mover a sku | MEDIA |
| E18 | Cancelado + Completado | ambas flags | Priorizar cancelled | MEDIA |
| E19 | Fila completamente vacía | Producto=NULL AND SKU=NULL AND DNI=NULL | Descartar | BAJA |
| E20 | Mismo UP en Status Intl Y Status Stock | cross-check | Priorizar Status Intl | ALTA |

---

## FASES DE EJECUCIÓN

### FASE 0: WIPE + SEED

**Sesión:** S1 | **Subagentes:** 1 (Claude directo) | **Tiempo:** ~5 min

```
PASO 0.1: TRUNCATE CASCADE (orden inverso FKs)
  → audit_log, payment_requests, stock_requests, attendance_logs
  → reviews, incidents, inventory_counts
  → customs_holds, courier_settlements, credit_card_transactions
  → bank_reconciliations, cashflow_entries, invoices, payments
  → dispatch_items, dispatches, traveler_payments
  → trackings, purchases, order_items, orders
  → addresses, clients, consignees
  → sales_channels, categories
  → division_mapping, state_mapping, barcode_mapping, migration_mapping
  PRESERVAR: legal_entities (4 rows)
  RESETEAR: todas las sequences a 1

PASO 0.2: Seed sales_channels
  Fuente: sale.channel.xlsx + Avance Ventas BD → Canales de venta
  Merge por código, limpiar basura, mapear company_brand + channel_type

PASO 0.3: Seed categories
  Fuente: Categorías finales 2026.xlsx (2,003 rows)

PASO 0.4: Seed consignees
  Fuente: Shipment Control → ConsignatariosUL (4,464) + ConsignatariosAztra (~1,000)

GATE 0: /codex-partner verificar counts
```

### FASE 1: CORE (clients + addresses + orders + items)

**Sesión:** S1 | **Subagentes:** 2 paralelos + 1 secuencial

```
SUBAGENTE-1A: Leer + Transformar Status Internacional 2026
  → Lee Segundo corte/Status Internacional 2025.xlsx → Status2025
  → Filtra 2026 (2,191 rows)
  → Aplica 20 reglas de error
  → Genera DataFrame limpio + reporte de errores

SUBAGENTE-1B: Leer + Transformar Status Stock 2026
  → Lee Status Stock 2025.xlsx → Stock2025
  → Filtra 2026 (786 rows)
  → Aplica mismas reglas
  → Genera DataFrame limpio + reporte de errores

MERGE (Claude Code directo):
  → Combina ambos DataFrames (2,977 rows)
  → Detecta E20 (duplicados cross-sheet)
  → Extrae: clients únicos, addresses únicos, orders agrupados, items

SUBAGENTE-1C: Migrar a PostgreSQL (secuencial por FKs)
  → INSERT clients → SETVAL sequence
  → INSERT addresses (FK: client_id)
  → INSERT orders (FK: client_id, address_id, legal_entity_id)
  → INSERT order_items (FK: order_id)
  → Verificar counts + integridad

GATE 1: /codex-partner
  □ clients count = unique DNIs
  □ orders count = unique UP#s
  □ order_items count = 2,977 (o menos si E19 descartó)
  □ 0 orphan order_items (todos tienen order_id válido)
  □ 0 orphan orders (todos tienen client_id válido)
```

### FASE 2: PURCHASES + TRACKINGS

**Sesión:** S2 | **Subagentes:** 3 paralelos

```
SUBAGENTE-2A: Purchases Internacional
  → Lee Compras Internacional 2026.xlsx → Internacional (160 rows)
  → Mapea columnas → purchases
  → Lookup item_id via reference_code → order_items
  → INSERT purchases
  → Reportar códigos sin match

SUBAGENTE-2B: Purchases Stock
  → Lee Compras Stock Aztra → Registro (540 rows 2026)
  → Mapea columnas → purchases (purchase_type=Stock)
  → Lookup item_id
  → INSERT purchases

SUBAGENTE-2C: Trackings
  → Lee Shipment Control → Shipment (3,310 rows 2026)
  → Enriquecer con Code Library → Shipment (2,648 rows) — dedup por Código de Compra
  → Lookup purchase_id via reference_code chain
  → INSERT trackings

GATE 2: /codex-partner
  □ purchases vinculados a items existentes
  □ trackings vinculados a purchases existentes
  □ Sin duplicados
```

### FASE 3: DISPATCHES + TRAVELER

**Sesión:** S2 o S3 | **Subagentes:** 2 paralelos

```
SUBAGENTE-3A: Dispatches + Dispatch Items
  → Lee Envios → Estructura Nueva (3,431 rows 2026)
  → Extraer dispatches (dedup por Codigo de Envio)
  → Extraer dispatch_items (1 por fila, lookup item_id)
  → INSERT dispatches + dispatch_items

SUBAGENTE-3B: Traveler Payments
  → Lee Shipment Control → Traveler (494 rows 2026)
  → Mapear columnas → traveler_payments
  → INSERT traveler_payments

GATE 3: /codex-partner
```

### FASE 4: FINANCIERO

**Sesión:** S3 | **Subagentes:** 4 paralelos

```
SUBAGENTE-4A: Payments
  → Lee Avance Ventas BD → Métodos de Pago
  → Filtrar 2026
  → Lookup order_id via "Numero UP"
  → INSERT payments

SUBAGENTE-4B: Cashflow
  → Lee Cashflow 2026.xlsx → Data 2026 (3,501 rows)
  → Mapear legal_entity_id por marca/cuenta
  → INSERT cashflow_entries

SUBAGENTE-4C: Courier Settlements + Customs
  → Lee Liquidacion Couriers 2026 → Alexim (1,273) + Pagos Impuestos (16)
  → INSERT courier_settlements + customs_holds

SUBAGENTE-4D: Bank Reconciliations
  → Lee 4 archivos de conciliaciones (Lukear, Saltalto, Olind, Benga)
  → Extraer bank sheets (BCP, IBK, BBVA, BofA, PayPal)
  → Mapear legal_entity_id por nombre archivo
  → INSERT bank_reconciliations

GATE 4: /codex-partner
```

### FASE 5: OPERACIONES + RRHH + SOPORTE

**Sesión:** S4 | **Subagentes:** 4 paralelos

```
SUBAGENTE-5A: Incidents
  → Lee Incidencias Grupo → Reclamos + MATRIZ2 (393 rows 2026)
  → Mapear tipo/grupo/estado
  → INSERT incidents

SUBAGENTE-5B: Employees + Attendance
  → Lee Resumen Tardanzas → Luker@s (997 employees) + Marcaciones 2026 (2,624)
  → INSERT employees + attendance_logs

SUBAGENTE-5C: Payment Requests
  → Lee 3 solicitudes: Reembolso Cliente (71, tipo REC), Personal (26, tipo REP), Pagos Varios (117, tipo VAR)
  → INSERT payment_requests

SUBAGENTE-5D: Stock Requests + Audit Log
  → Lee Compras Stock Aztra → Solicitud (48 rows)
  → Le TimeStamp de Status Internacional (2,333 rows 2026)
  → INSERT stock_requests + audit_log

GATE 5: /codex-partner
```

### FASE 6: INVOICES (tratamiento especial)

**Sesión:** S4 | **Subagente:** 1

```
SUBAGENTE-6A: Invoices
  → Lee Facturas consolidadas.xlsx → hojas 2026 + 2026-Q1
  → OJO: fechas almacenadas como texto/número, no como datetime
  → Parsear fechas manualmente
  → Mapear legal_entity_id, order_id
  → INSERT invoices

GATE 6: /codex-partner
```

### FASE 7: VALIDACIÓN FINAL

**Sesión:** S4 | **Subagente:** 1 (validador)

```
SUBAGENTE-7A: Validación completa
  1. Row counts por tabla vs fuente Excel
  2. Integridad referencial: 0 orphans en TODAS las FKs
  3. Spot check: 10 órdenes random → verificar chain completa
     (client → order → items → purchases → trackings → dispatches)
  4. Cross-check: SUM(total_sale_pen) en DB vs Excel
  5. Verificar enums: todos los valores dentro de rango
  6. Generar REPORTE-MIGRACION-FINAL-2026.md

GATE FINAL: /codex-partner review completo
```

---

## CONEXIÓN A BASE DE DATOS

```python
# Para TODOS los subagentes:
import psycopg2

conn = psycopg2.connect(
    host="unaluka-ultrainstinct-do-user-22892824-0.g.db.ondigitalocean.com",
    port=25060,
    dbname="defaultdb",
    user="doadmin",
    password="${ERP_PG_PASSWORD}",
    sslmode="require",
    options="-c search_path=erp"
)
```

---

## EXPECTATIVAS DE VOLUMEN FINAL

| Tabla | Rows esperados | Fuente principal |
|-------|----------------|------------------|
| legal_entities | 4 | Seed (existente) |
| sales_channels | ~60 | sale.channel + Avance Ventas |
| categories | 2,003 | Categorías 2026 |
| consignees | ~5,465 | Shipment Control |
| clients | ~1,500-2,000 | Status Intl + Stock (dedup DNI) |
| addresses | ~1,200-1,800 | Status Intl + Stock (dedup) |
| orders | ~1,800-2,200 | Status Intl + Stock (dedup UP#) |
| order_items | ~2,977 | 2,191 intl + 786 stock |
| purchases | ~700 | Compras Intl (160) + Stock Aztra (540) |
| trackings | ~3,310 | Shipment Control |
| dispatches | ~800-1,200 | Envios (dedup código envío) |
| dispatch_items | ~3,431 | Envios (1 por fila) |
| payments | ~500-1,000 | Métodos de Pago (2026) |
| cashflow_entries | 3,501 | Cashflow 2026 |
| bank_reconciliations | ~12,700 | 4 conciliaciones |
| courier_settlements | 1,273 | Liquidacion Alexim |
| customs_holds | 16 | Pagos Impuestos |
| invoices | ~7,628 | Facturas consolidadas |
| incidents | ~393 | Incidencias |
| traveler_payments | 494 | Shipment Control Traveler |
| employees | ~180-997 | Luker@s |
| attendance_logs | 2,624 | Marcaciones 2026 |
| payment_requests | ~214 | 3 solicitudes |
| stock_requests | 48 | Compras Stock Solicitud |
| audit_log | ~2,333 | TimeStamp |
| **TOTAL** | **~50,000+** | |

---

*Roadmap v2.0 generado 2026-03-22. Optimizado para ejecución en 4 sesiones Claude Code con subagentes paralelos y gates de validación Codex.*
