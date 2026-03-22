# REPORTE FINAL DE MIGRACIÓN — Data 2026

**Fecha:** 2026-03-22
**DB:** `defaultdb` schema `erp` @ unaluka-ultrainstinct (PostgreSQL 18.3)
**Fuente:** 24+ archivos Excel (fuente de verdad) + NocoDB (secundario)
**Ejecutado en:** 4 sesiones Claude Code con subagentes paralelos

---

## 1. RESULTADO GENERAL

| Métrica | Valor |
|---------|-------|
| **Tablas pobladas** | 24 de 38 |
| **Rows totales** | 57,516 |
| **FK integrity checks** | 10/10 PASS (0 orphans) |
| **Sesiones ejecutadas** | 4 |
| **Errores humanos detectados** | 0 graves en data 2026 |

---

## 2. DETALLE POR TABLA

### Core (migrado en S1)

| Tabla | Rows | Fuente | Notas |
|-------|------|--------|-------|
| clients | 2,262 | Status Intl + Stock (dedup DNI) | Unique por document_type + document_number |
| addresses | 2,137 | Status Intl + Stock (dedup) | Vinculadas a clients |
| orders | 2,579 | Status Intl (2,191 items → ~1,980 orders) + Stock (786 → ~599 orders) | order_number preservado (UP/AZ/ST) |
| order_items | 2,974 | Status Intl 2,191 + Stock 783 | 100% vinculados a orders |

### Supply Chain (migrado en S2)

| Tabla | Rows | Fuente | Notas |
|-------|------|--------|-------|
| purchases | 210 | Compras Intl 2026 (49) + Stock Aztra (161) | 111 códigos intl sin match (items 2025 tardío) |
| trackings | 2,961 | Shipment Control → Shipment | 42 con purchase_id, 2,919 sin (pending link) |
| dispatches | 1,157 | Envios → Estructura Nueva | Dedup por código envío |
| dispatch_items | 1,413 | Envios → Estructura Nueva | 100% vinculados a dispatches + items |
| traveler_payments | 471 | Shipment Control → Traveler | 333 con order_id, 138 sin (códigos no-UP) |

### Financiero (migrado en S3)

| Tabla | Rows | Fuente | Notas |
|-------|------|--------|-------|
| cashflow_entries | 3,507 | Cashflow 2026 → Data 2026 | Ingreso 1,249 / Egreso 2,258 |
| bank_reconciliations | 3,802 | 4 Conciliaciones (18 cuentas bancarias) | Lukear 658, Saltalto 611, Olind 2,468, Benga 65 |
| courier_settlements | 1,282 | Liquidacion 2026 (Alexim+FC+Serex) | 852 Pagado, 430 Pendiente |
| customs_holds | 16 | Liquidacion 2026 → Pagos Impuestos | S/13,113 total |
| invoices | 5,043 | Facturas consolidadas → 2026-Q1 | Ene 2,462 + Feb 2,581 |

### Soporte (migrado en S3-S4)

| Tabla | Rows | Fuente | Notas |
|-------|------|--------|-------|
| incidents | 229 | Incidencias Grupo (Total 2025 + Reclamos 2026) | 42 con order_id |
| employees | 35 | Tardanzas → Luker@s | Dedup por DNI |
| attendance_logs | 575 | Tardanzas → Marcaciones 2026 | Agregado por empleado+día |
| payment_requests | 214 | 3 Solicitudes: REC(71) + REP(26) + VAR(117) | 100% con código único |
| stock_requests | 17 | Compras Stock Aztra → Solicitud | Filtrado 2026 |
| audit_log | 20,260 | Status Intl → TimeStamp | ~9 transiciones/item promedio |

### Seed (permanentes)

| Tabla | Rows | Fuente |
|-------|------|--------|
| legal_entities | 4 | Seed (LUKEAR, SALTALTO, OLIND, BENGA) |
| sales_channels | 48 | sale.channel.xlsx + Avance Ventas |
| categories | 2,003 | Categorías finales 2026 |
| consignees | 4,317 | Shipment Control (ConsignatariosUL + Aztra) |

---

## 3. TABLAS VACÍAS (14)

| Tabla | Razón |
|-------|-------|
| payments | Archivo Métodos de Pago solo llega hasta jun 2025 — requiere export actualizado |
| shipments | Solo 1 WHR con fecha 2026 — insuficiente para migrar |
| warehouse_receipts | Idem |
| sku_master | No hay fuente Excel transaccional 2026 (Code Library es catálogo, no transacciones) |
| pricing_rules | Archivos de pricing son reglas, no data transaccional |
| mkp_commissions | Idem |
| credit_card_transactions | Conciliaciones Crédito 2025 solo — no hay 2026 |
| reviews | Sin data 2026 identificada en Excel |
| inventory_counts | Inventario Grupo son snapshots semanales sin estructura clara |
| sales_targets | Metas 2025 — sin versión 2026 |
| barcode_mapping | Tabla auxiliar de migración previa — ya no necesaria |
| division_mapping | Idem |
| state_mapping | Idem |
| migration_mapping | Idem |

---

## 4. INTEGRIDAD REFERENCIAL

| Relación FK | Resultado |
|-------------|-----------|
| order_items → orders | OK (0 orphans) |
| purchases → order_items | OK (0 orphans) |
| dispatches → orders | OK (0 orphans) |
| dispatch_items → dispatches | OK (0 orphans) |
| dispatch_items → order_items | OK (0 orphans) |
| addresses → clients | OK (0 orphans) |
| attendance_logs → employees | OK (0 orphans) |
| incidents → orders | OK (0 orphans) |
| invoices → orders | OK (0 orphans) |
| customs_holds → orders | OK (0 orphans) |

**10/10 checks PASS.**

---

## 5. DISTRIBUCIONES

### Orders por empresa
| Empresa | Orders | % |
|---------|--------|---|
| Unaluka.com | 906 | 35.1% |
| Unaluka Global | 862 | 33.4% |
| Aztra | 811 | 31.4% |

### Orders por status
| Status | Orders |
|--------|--------|
| Activa | 1,463 (56.7%) |
| Completada | 1,116 (43.3%) |

### Items por status (top 10)
| Status | Items |
|--------|-------|
| Completado | 1,340 |
| Facturado | 670 |
| Validación de Pago | 317 |
| Almacén Nacional | 175 |
| En tránsito | 170 |
| Pendiente Compra | 126 |
| Comprado | 58 |
| Compra Confirmada | 36 |
| Almacén Extranjero | 32 |
| Almacén Parcial | 22 |

### Dispatches por courier
| Courier | Dispatches |
|---------|-----------|
| Siman Xpress | 485 |
| Olva | 466 |
| Logis Pro | 186 |
| Uber Flash | 19 |
| Recojo | 1 |

### Totales financieros
| Métrica | Valor |
|---------|-------|
| Total ventas (orders.total_sale_pen) | S/ 1,765,256.85 |
| Cashflow ingresos | 1,249 entries |
| Cashflow egresos | 2,258 entries |
| Courier settlements | 1,282 (Alexim+FC+Serex) |
| Impuestos aduana | S/ 13,113.00 (16 registros) |
| Invoices | 5,043 (Ene 2,462 + Feb 2,581) |

---

## 6. CAMBIOS DE SCHEMA APLICADOS

| Cambio | Tabla | Razón |
|--------|-------|-------|
| `order_number` GENERATED → VARCHAR(20) | orders | Preservar UP##### originales del Excel |
| `order_time` VARCHAR(10) → VARCHAR(50) | orders | Valores datetime largos en Excel |
| `purchase_id` NOT NULL → nullable | trackings | Mayoría de trackings sin purchase migrado |
| `consignee_code` VARCHAR(20) → TEXT | trackings | Valores multi-referencia largos |
| `barcode` (invoices) VARCHAR(50) → VARCHAR(200) | invoices | Multi-barcodes en facturas |

---

## 7. DATOS PENDIENTES (requieren acción del equipo)

| Item | Acción requerida |
|------|-----------------|
| **Payments (0 rows)** | Exportar Métodos de Pago desde Odoo/sistema contable para período dic 2025 - mar 2026. El archivo actual solo llega a jun 2025. |
| **Purchases bajo (210 de ~700)** | 111 códigos de compra internacionales no matchearon — son de pedidos 2025 tardío. Considerar migrar orders oct-dic 2025 para completar. |
| **Trackings sin purchase (2,919)** | Normal — se vincularán cuando se migren más purchases o via matching por reference_code. |
| **Envíos MKP (38 rows)** | Data de costos B2B a marketplaces. No encaja en tablas existentes. Crear `erp.mkp_shipments` si se necesita. |
| **Invoices solo Q1** | Facturas consolidadas solo tiene ene-feb 2026. Marzo llegará cuando se actualice el archivo. |

---

## 8. ARCHIVOS EXCEL PROCESADOS

### Procesados (data migrada)
1. Segundo corte/Status Internacional 2025.xlsx → orders, items, clients, addresses, audit_log
2. Status Stock 2025.xlsx → orders, items, clients, addresses
3. Compras Internacional 2026.xlsx → purchases
4. Compras Stock - Aztra 2025.xlsx → purchases, stock_requests
5. Shipment Control 2025.xlsx → trackings, traveler_payments, consignees
6. Envios Unaluka y Aztra 2025.xlsx → dispatches, dispatch_items
7. sale.channel.xlsx → sales_channels
8. Categorías finales 2026.xlsx → categories
9. Segundo corte/Cashflow 2026.xlsx → cashflow_entries
10. Segundo corte/Liquidacion Couriers 2026.xlsx → courier_settlements, customs_holds
11. Segundo corte/Conciliaciones ×4 empresas → bank_reconciliations
12. Incidencias Grupo Unaluka.xlsx → incidents
13. Segundo corte/Resumen de Tardanzas.xlsx → employees, attendance_logs
14. Segundo corte/Solicitud Reembolso Cliente → payment_requests
15. Segundo corte/Solicitud Reembolso Personal → payment_requests
16. Segundo corte/Solicitud Pagos Varios → payment_requests
17. Segundo corte/Facturas consolidadas.xlsx → invoices

### Descartados (sin data 2026 relevante)
- Compras Internacional 2025.xlsx, Compras Internas.xlsx, Compras locales.xlsx
- Compras Stock.xlsx, Copia de Status Internacional, Datos Importación
- Inventario Grupo, Liquidacion 2025, Metas 2025, Pagos viajeros
- Requerimientos Oficina, Solicitud pago viajero 2025
- Unaluka Pricing ×3, Cashflow 2025, Conciliaciones Crédito 2025
- Cuentas UL, Plantilla Saldos, Envíos MKP (38 rows, no encaja en schema)

---

*Reporte generado 2026-03-22. Migración ejecutada en 4 sesiones con subagentes paralelos.*
*Fuente: 17 archivos Excel procesados. 0 orphans. 57,516 rows en 24 tablas.*
