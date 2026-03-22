# TASKS — Migración Data 2026

**Estado:** COMPLETADA (2026-03-22)
**Motor:** Claude Code (Opus 4.6) + Subagentes + Codex (GPT-5.4) como PM
**Referencia:** [ROADMAP-MIGRACION-2026.md](./ROADMAP-MIGRACION-2026.md)
**Reporte:** [REPORTE-MIGRACION-FINAL-2026.md](./REPORTE-MIGRACION-FINAL-2026.md)
**DB:** `defaultdb` schema `erp` @ unaluka-ultrainstinct PG 18.3
**Resultado:** 57,516 rows en 24 tablas, 10/10 FK checks PASS, 0 orphans

---

## SESIÓN 1: WIPE + SEED + CORE

### FASE 0 — Preparar DB limpia

- [x] **F0-01** WIPE: Truncar TODAS las tablas con data en schema erp (CASCADE). Preservar solo legal_entities (4 rows). Resetear todas las sequences a 1. Verificar: `SELECT tablename, n_live_tup FROM pg_stat_user_tables WHERE schemaname='erp' ORDER BY n_live_tup DESC;` → solo legal_entities > 0.
  - **Ejecutor:** Claude directo
  - **Dependencias:** Ninguna
  - **Verificación:** Todas las tablas vacías excepto legal_entities=4

- [x] **F0-02** SEED sales_channels (~60 rows): Leer `C:/DevUnaluka/sale.channel (sale.channel) (2).xlsx` (Sheet1, 55 canales) + `C:/DevUnaluka/Excels procesos/Avance de  Ventas BD.xlsx` (hoja "Canales de venta", 59 rows con grupo genérico). Merge por código canal. Limpiar: eliminar `web`, `cot`, `2q\\`, `MKP-AZ`, duplicados sin código. Mapear `company`: por prefijo (UL-GL→Unaluka Global, UL/UL-IN/UL-ST→Unaluka.com, AZ→Aztra). Mapear `channel_type`: Web/MKP/Directo/B2B/Otro. INSERT en `erp.sales_channels`.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F0-01
  - **Verificación:** count >= 55, no duplicados en channel_code

- [x] **F0-03** SEED categories (2,003 rows): Leer `C:/DevUnaluka/Categorías finales 2026.xlsx` (hoja "Categorías", cols A-E: División, Cat1, Cat2, Cat3, Cat4). INSERT directo en `erp.categories`. Validar: 3 divisiones, 27 Cat1 únicos.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F0-01
  - **Verificación:** count=2,003, UNIQUE constraint ok

- [x] **F0-04** SEED consignees (~5,465 rows): Leer `C:/DevUnaluka/Excels procesos/Shipment Control 2025.xlsx` hojas "ConsignatariosUL" (~4,464 rows) + "ConsignatariosAztra" (~1,000 rows). Cols: DNI, Nombre, Dirección, Distrito, RUC, Habilitado. INSERT en `erp.consignees`. Dedup por DNI.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F0-01
  - **Verificación:** count ~5,000+, dedup ok

- [x] **F0-GATE** /codex-partner: "Verificar FASE 0: sales_channels count, categories count=2003, consignees count, legal_entities=4. Todos los enums válidos. 0 data en tablas core."

### FASE 1 — Core: Clients + Addresses + Orders + Order Items

- [x] **F1-01** EXTRAER + TRANSFORMAR Status Internacional 2026: Leer `C:/DevUnaluka/Excels procesos/Segundo corte/Status Internacional 2025.xlsx` → hoja "Status2025" (row 3=headers, row 4+=data, 100 cols). Filtrar: col 2 (Fecha ingreso) >= 2026-01-01. Resultado: 2,191 rows. Aplicar 20 reglas de error del ROADMAP sección "DETECCIÓN DE ERRORES". Generar DataFrame limpio + imprimir resumen de errores encontrados (count por tipo). NO insertar en DB aún.
  - **Ejecutor:** Subagente (opus)
  - **Dependencias:** F0-GATE
  - **Output:** DataFrame en memoria + reporte de errores

- [x] **F1-02** EXTRAER + TRANSFORMAR Status Stock 2026: Leer `C:/DevUnaluka/Excels procesos/Status Stock 2025.xlsx` → hoja "Stock2025". Filtrar 2026: col "Fecha" >= 2026-01-01. Resultado: 786 rows. Leer headers primero (son diferentes a Status Intl). Mapear a misma estructura que F1-01. Aplicar mismas reglas de error. Sale_type='Stock' para todos. NO insertar en DB aún.
  - **Ejecutor:** Subagente (opus)
  - **Dependencias:** F0-GATE
  - **Output:** DataFrame en memoria + reporte de errores

- [x] **F1-03** MERGE + DEDUP + MIGRAR CORE: Combinar DataFrames de F1-01 y F1-02 (~2,977 rows). Detectar E20 (mismo UP# en ambos). Luego ejecutar secuencialmente:
  1. Extraer clients únicos (GROUP BY document_type+document_number) → INSERT `erp.clients`
  2. Extraer addresses únicos (GROUP BY client+dirección) → INSERT `erp.addresses`
  3. Extraer orders únicos (GROUP BY Nro de Pedido) → INSERT `erp.orders`
     - **CRITICAL:** order_number es GENERATED = 'UP' || LPAD((id+1000000), 7, '0'). Para que UP15983 funcione, necesitamos id=5983. Opción: INSERT con id explícito + SETVAL. O: usar campo separado como legacy_order_number y dejar id auto.
  4. INSERT order_items (1 por fila, FK: order_id)
  - **Ejecutor:** Subagente (opus) — debe tener acceso a DB
  - **Dependencias:** F1-01, F1-02
  - **Verificación:** clients > 0, orders > 0, order_items ~2,977, 0 orphans

- [x] **F1-GATE** /codex-partner: "Verificar FASE 1: clients count matches unique DNIs from Excel. orders count matches unique UP#s. order_items=sum of Intl+Stock rows. 0 orphan items. Spot check 3 random UP#s: client link, address link, item count."

---

## SESIÓN 2: PURCHASES + TRACKINGS + DISPATCHES

### FASE 2 — Purchases

- [x] **F2-01** PURCHASES Internacional: Leer `C:/DevUnaluka/Excels procesos/Compras Internacional 2026.xlsx` → hoja "Internacional" (row 1=headers, 160 rows). Mapear cols → `erp.purchases` según ROADMAP. Lookup `item_id` via col 5 (Código de Compra) → `order_items.reference_code`. Reportar códigos sin match. INSERT en `erp.purchases`.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F1-GATE
  - **Verificación:** count=160 (o menos si sin match), todos item_id válidos

- [x] **F2-02** PURCHASES Stock Aztra: Leer `C:/DevUnaluka/Excels procesos/Compras Stock - Aztra 2025.xlsx` → hoja "Registro". Filtrar 2026 (540 rows). Mapear cols → `erp.purchases` (purchase_type=Stock). Lookup item_id via SKU o Código de Compra. INSERT.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F1-GATE
  - **Verificación:** count ~540

### FASE 3 — Trackings + Traveler + Dispatches

- [x] **F3-01** TRACKINGS: Leer `C:/DevUnaluka/Excels procesos/Shipment Control 2025.xlsx` → hoja "Shipment" (filtrar 2026: 3,310 rows). Cols: UP, Código de Compra, Tracking Courier, WR, Peso, Serial, fechas. Lookup `purchase_id` via Código de Compra → order_items.reference_code → purchases.item_id. Si no hay purchase, vincular directo a item. INSERT en `erp.trackings`.
  - **Ejecutor:** Subagente (opus) — requiere JOINs complejos
  - **Dependencias:** F2-01, F2-02
  - **Verificación:** count ~3,310, FKs válidos

- [x] **F3-02** TRAVELER PAYMENTS: Leer Shipment Control → hoja "Traveler" (filtrar 2026: 494 rows). Cols: Fecha, Viajero, UP, Código Compra, Producto, Comisión, Delivery. Lookup order_id via UP. INSERT `erp.traveler_payments`.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F1-GATE
  - **Verificación:** count ~494

- [x] **F3-03** DISPATCHES + DISPATCH_ITEMS: Leer `C:/DevUnaluka/Excels procesos/Envios Unaluka y Aztra 2025.xlsx` → hoja "Estructura Nueva" (filtrar 2026: 3,431 rows, cols: Codigo Envio, Codigo Orden, Codigo Compra, Courier, Estado, Fechas, Producto, SKU, etc.). Extraer dispatches: GROUP BY Codigo de Envio. Extraer dispatch_items: 1 por fila. Lookup order_id via "Codigo De Orden" → orders. Lookup item_id via "Codigo de Compra" → order_items. INSERT `erp.dispatches` + `erp.dispatch_items`.
  - **Ejecutor:** Subagente (opus)
  - **Dependencias:** F1-GATE
  - **Verificación:** dispatches count < 3,431 (dedup), dispatch_items ~3,431

- [x] **F3-GATE** /codex-partner: "Verificar sesión 2: purchases total, trackings total, dispatches+items totals. FK chain: order_items → purchases → trackings ok. dispatch_items → dispatches → orders ok. 0 orphans."

---

## SESIÓN 3: FINANCIERO

### FASE 4 — Payments + Cashflow + Courier + Bank

- [x] **F4-01** PAYMENTS: Leer `C:/DevUnaluka/Excels procesos/Avance de  Ventas BD.xlsx` → hoja "Métodos de Pago" (7,636 total). Filtrar 2026 por col "Fecha". Cols: Canal ventas, Cliente, Comercial, Cuenta, Diario (=method), DNI, Fecha, Importe, Numero UP, Tipo Abono, Verificado. Lookup order_id via "Numero UP" → orders.order_number. INSERT `erp.payments`.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F1-GATE
  - **Verificación:** count 2026, order_ids válidos

- [x] **F4-02** CASHFLOW: Leer `C:/DevUnaluka/Excels procesos/Segundo corte/Cashflow 2026.xlsx` → hoja "Data 2026" (3,501 rows). Cols: Cuentas, Mes, Fecha, Concepto, Monto, Sucursal, Num OP, Mov, Marca, Tipo de mov, Grupo, Subgrupo 1, Subgrupo 2, Tipo de gasto. Mapear legal_entity_id por "Marca"/"Cuentas". INSERT `erp.cashflow_entries`.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F0-GATE
  - **Verificación:** count=3,501

- [x] **F4-03** COURIER SETTLEMENTS + CUSTOMS: Leer `C:/DevUnaluka/Excels procesos/Segundo corte/Liquidacion Couriers 2026.xlsx`:
  - Hoja "Alexim" (1,273 rows) → `erp.courier_settlements`
  - Hoja "Firstclass" (6 rows) → `erp.courier_settlements`
  - Hoja "Serex" (3 rows) → `erp.courier_settlements`
  - Hoja "Pagos de Impuestos" (16 rows) → `erp.customs_holds`
  INSERT en tablas respectivas.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F0-GATE
  - **Verificación:** courier_settlements ~1,282, customs_holds=16

- [x] **F4-04** BANK RECONCILIATIONS: Leer 4 archivos de conciliaciones en `Segundo corte/`:
  - Conciliaciones Empresa Lukear 2026.xlsx → bank sheets: Bcp Soles 2060, Bcp Dolares 5145, Ibk Soles 9056, Ibk Dolares 9063, BBVA, etc. → legal_entity_id=1
  - Conciliaciones Empresa Saltalto 2026.xlsx → Bcp Soles 5055, Bcp Dolares 7140 → legal_entity_id=2
  - Conciliaciones Empresa Olind 2026.xlsx → Bcp Soles 9014, Bcp Dolares 2169, Ibk Soles 2877, Ibk Dolares 2884, Bofa 0576, Paypal → legal_entity_id=3
  - Conciliaciones Empresa Benga 2026.xlsx → Bcp Soles 8017, Bcp Dolares 6183 → legal_entity_id=4
  Cada hoja bancaria tiene estructura similar: Mes, Fecha, Concepto, Monto, Saldo, Sucursal, Num OP, Mov, Marca, Tipo mov, Comprobante, etc.
  INSERT en `erp.bank_reconciliations`.
  - **Ejecutor:** Subagente (opus) — muchos archivos, estructura variable
  - **Dependencias:** F0-GATE
  - **Verificación:** count ~12,700 total

- [x] **F4-GATE** /codex-partner: "Verificar FASE 4: payments con order_ids válidos, cashflow=3501, courier_settlements+customs count, bank_reconciliations total across 4 entities."

---

## SESIÓN 4: SOPORTE + VALIDACIÓN

### FASE 5 — Operaciones + RRHH + Requests

- [x] **F5-01** INCIDENTS: Leer `C:/DevUnaluka/Excels procesos/Incidencias Grupo Unaluka.xlsx` → hojas "Reclamos" (58 rows 2026) + "MATRIZ2" (335 rows 2026). Mapear: tipo incidencia, grupo, estado, monto, orden (UP#). Lookup order_id. INSERT `erp.incidents`.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F1-GATE
  - **Verificación:** count ~393

- [x] **F5-02** EMPLOYEES + ATTENDANCE: Leer `C:/DevUnaluka/Excels procesos/Segundo corte/Resumen de Tardanzas.xlsx`:
  - Hoja "Luker@s" o "Colaboradores" (~180-997 rows) → `erp.employees` (dedup por DNI)
  - Hoja "Marcaciones 2026" (2,624 rows) → `erp.attendance_logs` (lookup employee_id)
  INSERT en ambas tablas.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F0-GATE
  - **Verificación:** employees count, attendance=2,624

- [x] **F5-03** PAYMENT REQUESTS (3 tipos): Leer de `Segundo corte/`:
  - "Solicitud de Reembolso a Cliente UL 2026 (Respuestas).xlsx" → 71 rows, tipo=Reembolso Cliente, códigos REC0001-REC0071
  - "Solicitud de Reembolso del Personal UL 2026 (Respuestas).xlsx" → 26 rows, tipo=Reembolso Personal, códigos REP0001-REP0026
  - "Solicitud Pagos Varios 2026 (Respuestas).xlsx" → 117 rows, tipo=Pagos Varios, códigos VAR0001-VAR0117
  Mapear: request_type, status, amount, marca→legal_entity_id. INSERT `erp.payment_requests`.
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F0-GATE
  - **Verificación:** count=214 total

- [x] **F5-04** STOCK REQUESTS + AUDIT LOG:
  - Stock: Leer Compras Stock Aztra → "Solicitud" (48 rows 2026) → `erp.stock_requests`
  - Audit: Leer Segundo corte/Status Internacional → "TimeStamp" (filtrar 2026: ~2,333 rows) → `erp.audit_log`
  - **Ejecutor:** Subagente (sonnet)
  - **Dependencias:** F1-GATE (audit necesita order_items)
  - **Verificación:** stock_requests=48, audit_log ~2,333

- [x] **F5-GATE** /codex-partner: "Verificar FASE 5: incidents, employees, attendance, payment_requests=214, stock_requests=48, audit_log."

### FASE 6 — Invoices (tratamiento especial)

- [x] **F6-01** INVOICES: Leer `C:/DevUnaluka/Excels procesos/Segundo corte/Facturas consolidadas.xlsx` → hojas "2026" y "2026-Q1". **ATENCIÓN:** Las fechas en este archivo NO son datetime — están como texto o números de mes. El subagente debe: leer headers, identificar formato de fechas, parsear manualmente, mapear cols → `erp.invoices`. Lookup order_id si hay UP#. Mapear legal_entity_id por empresa/marca. INSERT.
  - **Ejecutor:** Subagente (opus) — archivo complejo 38.3MB
  - **Dependencias:** F1-GATE
  - **Verificación:** count ~7,628 total

- [x] **F6-GATE** /codex-partner: "Verificar invoices: count, legal_entity_ids válidos, no NULLs en campos obligatorios."

### FASE 7 — Validación Final

- [x] **F7-01** VALIDACIÓN COMPLETA: Ejecutar queries de validación:
  ```sql
  -- 1. Row counts
  SELECT tablename, n_live_tup FROM pg_stat_user_tables WHERE schemaname='erp' ORDER BY n_live_tup DESC;

  -- 2. Orphan check (TODAS las FKs)
  SELECT 'order_items' as tbl, count(*) FROM erp.order_items oi LEFT JOIN erp.orders o ON oi.order_id=o.id WHERE o.id IS NULL;
  SELECT 'orders-clients' as tbl, count(*) FROM erp.orders o LEFT JOIN erp.clients c ON o.client_id=c.id WHERE o.client_id IS NOT NULL AND c.id IS NULL;
  -- ... etc para todas las 25 FKs

  -- 3. Spot check 5 órdenes random
  SELECT o.order_number, c.full_name, count(oi.id) as items, count(p.id) as purchases
  FROM erp.orders o
  JOIN erp.clients c ON o.client_id=c.id
  JOIN erp.order_items oi ON oi.order_id=o.id
  LEFT JOIN erp.purchases p ON p.item_id=oi.id
  GROUP BY o.id, c.full_name
  ORDER BY random() LIMIT 5;

  -- 4. Financial cross-check
  SELECT SUM(total_sale_pen) FROM erp.orders;
  ```
  Comparar totales con Excel. Generar `REPORTE-MIGRACION-FINAL-2026.md`.
  - **Ejecutor:** Subagente (opus)
  - **Dependencias:** TODAS las fases anteriores
  - **Verificación:** 0 orphans, counts match, totales match

- [x] **F7-GATE** /codex-partner: "Review final: all tables populated, 0 orphans, financial totals match Excel source. Migration complete."

---

## RESUMEN DE EJECUCIÓN

| Sesión | Tasks | Subagentes | Tablas |
|--------|-------|------------|--------|
| S1 | F0-01→F1-GATE | 4 (3 seed paralelos + 1 core) | sales_channels, categories, consignees, clients, addresses, orders, order_items |
| S2 | F2-01→F3-GATE | 5 (paralelos donde posible) | purchases, trackings, traveler_payments, dispatches, dispatch_items |
| S3 | F4-01→F4-GATE | 4 paralelos | payments, cashflow_entries, courier_settlements, customs_holds, bank_reconciliations |
| S4 | F5-01→F7-GATE | 5 + validador | incidents, employees, attendance_logs, payment_requests, stock_requests, audit_log, invoices |

**Total: 25 tasks + 7 gates = 32 checkpoints**
**Total tablas a poblar: 27 de 34** (7 quedan vacías: sku_master, pricing_rules, mkp_commissions, warehouse_receipts, reviews, inventory_counts, sales_targets — sin data 2026 suficiente o dependencia de sistemas externos)

---

## NOTAS PARA CLAUDE CODE

1. **Cada subagente recibe:** ruta del Excel, nombre de hoja, rango de filas, mapeo de columnas, credenciales DB, y reglas de error aplicables.
2. **NO crear scripts .py/.js en los repos.** Todo se ejecuta inline en el subagente.
3. **Usar `psycopg2.extras.execute_values`** para batch inserts (100x más rápido que row-by-row).
4. **Siempre COMMIT** después de cada INSERT batch.
5. **Si un subagente falla:** reportar error, NO reintentar automáticamente. El orquestador decide.
6. **Context window:** cada subagente trabaja con 1-2 archivos máximo. Si necesita más, dividir en sub-tasks.
7. **El ROADMAP tiene el mapeo columna-por-columna.** Los subagentes deben referenciarlo.

---

*TASKS.md v2.0 — 2026-03-22. Diseñado para ejecución autónoma por Claude Code en 4 sesiones.*
