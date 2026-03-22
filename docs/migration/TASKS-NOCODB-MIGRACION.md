# TASKS — Migración Complementaria NocoDB → ERP PostgreSQL

**Estado:** COMPLETADA (2026-03-22) — 61,691 rows en 25 tablas, 13/13 FK PASS
**Fecha:** 2026-03-22
**Referencia:** [AUDITORIA-NOCODB-2026-03-22.md](./AUDITORIA-NOCODB-2026-03-22.md)
**DB Fuente:** NocoDB PG `prod_apps_nocodb` @ db-postgresql-nyc1-64435 (prefix `nc_supm__`)
**DB Destino:** ERP PG `defaultdb` schema `erp` @ unaluka-ultrainstinct
**Regla:** Solo data 2026 REAL (validada con múltiples campos). NO duplicar data del Excel ya migrada. Limpiar ANTES de migrar.

---

## CONFIGURACIÓN DE SUBAGENTES

```
┌──────────────────────────────────────────────────────────────┐
│  ORQUESTADOR (Claude Code principal)                         │
│  Lee TASKS-NOCODB-MIGRACION.md → Asigna fases → Gates       │
│                                                               │
│  CONEXIONES (para todos los subagentes):                      │
│                                                               │
│  NocoDB (READ ONLY):                                          │
│    host: db-postgresql-nyc1-64435-do-user-22892824-0.m.db.   │
│          ondigitalocean.com                                   │
│    port: 25060                                                │
│    db:   prod_apps_nocodb                                     │
│    user: doadmin                                              │
│    pw:   ${NOCODB_PG_PASSWORD}                               │
│    ssl:  require                                              │
│    Tables: nc_supm__ERP - Ordenes (24,931)                    │
│            nc_supm__ERP - Items Status (31,018)               │
│            nc_supm__ERP - Clientes (19,522)                   │
│            nc_supm__ERP - Direcciones (7,070)                 │
│            nc_supm___ERP - Pagos (408)                        │
│            nc_supm___ERP - Item Seguimiento (30,851)          │
│                                                               │
│  ERP (READ/WRITE):                                            │
│    host: unaluka-ultrainstinct-do-user-22892824-0.g.db.       │
│          ondigitalocean.com                                   │
│    port: 25060                                                │
│    db:   defaultdb                                            │
│    user: doadmin                                              │
│    pw:   ${ERP_PG_PASSWORD}                                  │
│    ssl:  require                                              │
│    options: -c search_path=erp                                │
│                                                               │
│  REGLAS:                                                      │
│    - NocoDB es READ ONLY — nunca modificar                    │
│    - Validar CADA registro con 2+ campos de fecha             │
│    - Dedup contra ERP existente ANTES de INSERT               │
│    - Reportar TODA anomalía encontrada                        │
│    - NO crear scripts en repos — todo inline                  │
│    - Usar execute_values para batch inserts                   │
└──────────────────────────────────────────────────────────────┘
```

### Asignación de subagentes por fase

| Fase | Subagentes | Modelo | Scope |
|------|-----------|--------|-------|
| A (Limpieza) | 1 opus | opus | Transformación en DataFrame — NO toca DB aún |
| B (Clientes+Dirs) | 1 sonnet | sonnet | INSERT clients + addresses |
| C (Órdenes) | 1 opus | opus | INSERT orders (manejo de order_number) |
| D (Items) | 1 opus | opus | INSERT items (limpieza SKU/barcode/estado) |
| E (Payments) | 1 sonnet | sonnet | INSERT payments (FK chain NocoDB→ERP) |
| F (Trackings) | 1 sonnet | sonnet | INSERT nuevos + enriquecer existentes |
| G (Validación) | 1 opus | opus | Queries de verificación + reporte |

---

## SESIÓN N1: FASES A + B + C (Limpieza + Clientes + Órdenes)

### FASE A — Extraer y limpiar data NocoDB en memoria

- [x] **NA-01** EXTRAER órdenes post-cutoff: Query NocoDB `nc_supm__ERP - Ordenes` WHERE created_at >= '2026-03-10' AND Fecha_Ingreso_Pedido_Status >= '2026-01-01'. Esto da ~681 órdenes. Agregar 14 manuales del Mar 9 (created_at entre 14:17 y 23:59 del 2026-03-09). Total esperado: ~695. Guardar en DataFrame.
  - **Validación doble:** created_at Y Fecha_Ingreso ambos en 2026
  - **Excluir:** Rows donde Fecha_Ingreso < 2026-01-01 (son 2025 late-entry)
  - **Ejecutor:** Subagente opus
  - **Output:** DataFrame `df_orders_noco` (~695 rows)

- [x] **NA-02** EXTRAER items vinculados a las 695 órdenes: Query NocoDB `nc_supm__ERP - Items Status` WHERE `nc_supm__ERP - Ordenes_id` IN (ids de NA-01). También incluir items 2026 huérfanos con created_at 2026 AND Fecha_Ingreso 2026 que NO estén ya en ERP (por reference_code/C_digo_de_Compra).
  - **Validación doble:** Verificar que cada item tenga Producto no vacío
  - **Excluir:** Ghost rows (4), rows con created_at 2026 pero Fecha_Ingreso 2025
  - **Ejecutor:** Mismo subagente opus
  - **Output:** DataFrame `df_items_noco` (~683-1,463 rows)

- [x] **NA-03** LIMPIAR data en DataFrames (NO tocar NocoDB):
  1. **Multi-SKU split:** Rows con " / " en SKU → expandir a rows individuales (269 rows → ~800+)
  2. **SKU = '/':** Setear NULL
  3. **Barcodes:** ASIN (B0...) → mover a campo asin. 'false' → NULL. '' → NULL. UG/UL en barcode → mover a sku
  4. **Estados normalizados:** "En Tránsito"/"En tránsito"/"En transito" → "En transito". Idem para "En coordinación"/"En Coordinacion" → "En coordinacion"
  5. **Cancelado conflict:** Si Cancelado='Cancelado' AND Estado activo → status='Cancelado', cancelled=true
  6. **Empresa normalización:** "SALTALTO SOCIEDAD..." → Aztra (entity 2), "LUKEAR..." → Unaluka Global (1), "OLIND..." → Unaluka.com (3), "BENGA..." → Grupo Unaluka (4), "Aztra Stock" → Aztra (2) con sale_type=Stock
  7. **Cantidad negativa (539):** Marcar como cancelled=true si qty < 0, convertir a ABS
  8. **Fecha 1899-12-30:** → NULL
  9. **DSK- duplicados:** Agregar sufijo incremental (-2, -3) para hacer únicos
  10. **Dedup contra ERP:** Excluir rows cuyo reference_code ya existe en erp.order_items
  - **Ejecutor:** Mismo subagente opus
  - **Output:** DataFrames limpios + reporte de transformaciones aplicadas

- [x] **NA-GATE** Imprimir: counts pre/post limpieza, transformaciones aplicadas por tipo, rows descartados y razón.

### FASE B — Migrar clientes y direcciones nuevas

- [x] **NB-01** EXTRAER clientes de las 695 órdenes NocoDB: Query NocoDB Clientes vinculados a esas órdenes (via FK). Dedup contra erp.clients existentes (match por document_number). Solo INSERT los que NO existen en ERP.
  - **Ejecutor:** Subagente sonnet
  - **Verificación:** count nuevos clientes, 0 duplicados con ERP

- [x] **NB-02** EXTRAER direcciones de las 695 órdenes: Query NocoDB Direcciones vinculadas. Limpiar department='false'→NULL. Dedup contra erp.addresses existentes. INSERT nuevas con client_id correcto.
  - **Ejecutor:** Mismo subagente sonnet
  - **Verificación:** count nuevas direcciones, FK client_id válidos

- [x] **NB-GATE** Verificar: nuevos clientes insertados, nuevas direcciones insertadas, 0 orphans.

### FASE C — Migrar 695 órdenes post-cutoff

- [x] **NC-01** INSERT órdenes NocoDB en erp.orders:
  - **Order number handling:** NocoDB genera UP10##### (formula UP + 1000000 + Id). ERP ya cambió order_number a VARCHAR regular. Opciones:
    - Opción 1: Insertar con format NocoDB (UP1025780) — diferente format que Excel (UP15983)
    - Opción 2: Renumerar como continuación del Excel (UP17798, UP17799...)
    - **DECISIÓN: Opción 1** — preservar el UP10##### de NocoDB. Es el identificador real del negocio en NocoDB. Agregar columna `source` = 'nocodb' para distinguir del Excel.
  - Mapear: Empresa → company + legal_entity_id, seller(Vendedor), sales_channel(Canal_de_Venta), total_sale_pen(Total), created_at, all date fields
  - Lookup client_id por DNI → erp.clients (incluir los recién insertados en NB-01)
  - Lookup address_id por client → erp.addresses
  - **Ejecutor:** Subagente opus
  - **Verificación:** count = ~695, 0 orphan client_ids, order_numbers únicos

- [x] **NC-GATE** Verificar: órdenes insertadas, company distribution matches audit, 0 duplicados.

---

## SESIÓN N2: FASES D + E + F (Items + Payments + Trackings)

### FASE D — Migrar items NocoDB

- [x] **ND-01** INSERT items limpios en erp.order_items:
  - Usar DataFrame limpio de NA-03
  - Vincular order_id via order_number → erp.orders
  - Mapear: reference_code, sku (limpio), sku_mkp, product_name, quantity (ABS si negativo), all costs, status (normalizado), division (via Cat1→categories lookup), cancelled
  - **Multi-SKU:** Las rows que se expandieron en NA-03 mantienen el mismo order_id pero con SKUs individuales y qty=1 cada uno
  - **Ejecutor:** Subagente opus
  - **Verificación:** count items, 0 orphan order_ids, status enums válidos

- [x] **ND-GATE** Verificar: items insertados, distribution por status, por empresa. Cross-check count vs auditoría.

### FASE E — Migrar 408 payments

- [x] **NE-01** MIGRAR payments desde NocoDB:
  - Query NocoDB `nc_supm___ERP - Pagos` (408 rows, todas 2026)
  - **FK chain para vincular a ERP orders:**
    1. NocoDB Pagos tiene FK a NocoDB Ordenes (via junction table o direct FK)
    2. NocoDB Ordenes tiene Order_ID (el UP10##### number)
    3. Buscar ese order_number en erp.orders
    4. Si no existe (orden no migrada) → set order_id=NULL
  - **PROBLEMA:** erp.payments.order_id es NOT NULL con FK. Si hay pagos sin orden en ERP:
    - Opción A: ALTER payments.order_id para ser nullable
    - Opción B: Solo insertar pagos con orden match
    - **DECISIÓN: Opción A** — ALTER a nullable, insertar todos, reportar huérfanos
  - Mapear: amount, method(Metodo_de_Pago→method), bank(Banco), payment_date(Fecha_de_ingreso), deposit_type(Tipo_Pago), status(Estado→enum), operation_code(Codigo_de_Operacion)
  - **Ejecutor:** Subagente sonnet
  - **Verificación:** count=408, status distribution matches audit

- [x] **NE-GATE** Verificar: payments insertados, monto total ~S/387K, payments con order_id vs sin.

### FASE F — Migrar y enriquecer trackings

- [x] **NF-01** INSERT 733 trackings NocoDB-only:
  - Query NocoDB Item Seguimiento WHERE Fecha_Compra year = 2026 AND tracking_number NOT IN (SELECT tracking_number FROM erp.trackings)
  - Lookup purchase_id via reference_code chain (si existe purchase)
  - Mapear: tracking_number, carrier, tracking_status (derivar de fechas), weight, serial, all dates, Tarjeta, Comprador, classification
  - **Ejecutor:** Subagente sonnet
  - **Verificación:** count ~733, FKs válidos donde aplique

- [x] **NF-02** ENRIQUECER 1,117 trackings existentes con datos NocoDB-only:
  - Para trackings que existen en AMBOS sistemas (matched por tracking_number):
  - UPDATE campos que están NULL en ERP pero tienen valor en NocoDB: Tarjeta→credit_card (en purchase), Comprador→buyer (en purchase), Viajero→traveler_name, classification
  - **Solo UPDATE campos NULL — nunca sobreescribir data existente**
  - **Ejecutor:** Mismo subagente sonnet
  - **Verificación:** count updates, campos enriquecidos

- [x] **NF-GATE** Verificar: nuevos trackings + updates aplicados.

---

## SESIÓN N3: FASE G (Validación final + Reporte)

### FASE G — Validación completa post-NocoDB

- [x] **NG-01** VALIDACIÓN INTEGRAL:
  1. Row counts todas las tablas (antes vs después)
  2. FK integrity (10+ checks)
  3. Dedup check: 0 order_numbers duplicados
  4. Dedup check: 0 reference_codes duplicados en order_items
  5. Cross-check financiero: SUM(total_sale_pen) de nuevas órdenes ≈ S/495K
  6. Cross-check payments: SUM(amount) ≈ S/387K
  7. Spot check: 5 órdenes NocoDB random — cadena completa
  8. Verificar que data Excel original NO fue afectada
  - **Ejecutor:** Subagente opus
  - **Output:** Reporte completo

- [x] **NG-02** GENERAR REPORTE: `REPORTE-MIGRACION-NOCODB-2026.md` con:
  - Antes/después por tabla
  - Data migrada por fuente (Excel vs NocoDB)
  - Issues encontrados y resueltos
  - Data descartada y razón
  - Totales financieros
  - **Ejecutor:** Claude directo

- [x] **NG-GATE** /codex-partner: Review final completo.

---

## RESUMEN DE SESIONES

| Sesión | Fases | Subagentes | Tablas afectadas |
|--------|-------|------------|------------------|
| **N1** | A + B + C | 2 (opus + sonnet) | clients, addresses, orders |
| **N2** | D + E + F | 2 (opus + sonnet) | order_items, payments, trackings |
| **N3** | G | 1 (opus) | Validación + reporte |

### Volúmenes esperados post-migración

| Tabla | Actual ERP | + NocoDB | Total |
|-------|-----------|----------|-------|
| clients | 2,262 | +~1,500 | ~3,762 |
| addresses | 2,137 | +~1,000 | ~3,137 |
| orders | 2,579 | +695 | ~3,274 |
| order_items | 2,974 | +683-1,463 | ~3,657-4,437 |
| payments | 0 | +408 | 408 |
| trackings | 2,961 | +733 | ~3,694 |
| **TOTAL adicional** | | **+5,019-5,799** | |

### Decisiones tomadas

| # | Decisión | Razón |
|---|----------|-------|
| 1 | Order numbers NocoDB preservados como UP10##### | Son los IDs reales de negocio en NocoDB |
| 2 | payments.order_id → nullable | 60 pagos huérfanos, no bloquear migración |
| 3 | Multi-SKU split en rows individuales | 1 row por item es el modelo correcto del schema |
| 4 | DSK- duplicados → sufijo incremental | Mantener unicidad sin perder datos |
| 5 | Items qty negativa → ABS + cancelled=true | Son reversals contables |
| 6 | 780 items sin fecha → incluir si tienen orden 2026 vinculada | Conservador: mejor migrar de más que de menos |

---

*TASKS creado 2026-03-22. Basado en auditoría de 4 subagentes contra NocoDB PROD.*
