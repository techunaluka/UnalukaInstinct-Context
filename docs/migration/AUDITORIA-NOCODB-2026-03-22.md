# AUDITORÍA NocoDB Unaluka Flow — Data 2026

**Fecha:** 2026-03-22
**Fuente:** NocoDB PostgreSQL PROD (nc_supm__ prefix)
**Objetivo:** Identificar data 2026 REAL que SOLO existe en NocoDB y NO fue migrada desde Excel
**Método:** 4 subagentes paralelos con validación cruzada de múltiples campos de fecha

---

## 1. RESUMEN EJECUTIVO

| Métrica | Valor |
|---------|-------|
| **Órdenes NocoDB-only 2026** | ~695 (681 post-cutoff + 14 manuales) |
| **Items NocoDB-only 2026 genuinos** | ~683 confirmados + 780 por revisar |
| **Payments NocoDB** | 408 (ERP tiene 0 — gap total) |
| **Clientes NocoDB-only (vinculados a 2026)** | 3,703 |
| **Trackings NocoDB-only** | 733 |
| **Data Quality Issues detectados** | 16 tipos, ~4,000+ rows afectados |
| **Data 2025 disfrazada de 2026** | 2,790 órdenes + 1,434 items (NO migrar) |

---

## 2. ÓRDENES: Qué existe en NocoDB que NO está en ERP

### Estado actual
| Sistema | Órdenes 2026 |
|---------|-------------|
| ERP (migrado de Excel) | 2,579 |
| NocoDB (created_at 2026) | 5,280 |
| En ambos (match por order_number) | ~1,730 |
| Solo NocoDB | ~3,550 |

### Clasificación de los 3,550 NocoDB-only

| Categoría | Count | Acción | Razón |
|-----------|-------|--------|-------|
| **Post-cutoff (Mar 10-22)** | **681** | MIGRAR | Órdenes nuevas después de que el Excel dejó de actualizarse |
| **Manuales Mar 9 tarde** | **14** | MIGRAR | Órdenes ingresadas después de las 14:17 del último día del Excel |
| **Shopify pre-cutoff** | 129 | VERIFICAR | Posibles duplicados — NocoDB usa ID Shopify interno, ERP usa ID marketplace |
| **2025 late-entry** | 2,790 | NO MIGRAR | Fecha ingreso 2025, created_at 2026 (batch import marzo) |

### Desglose de las 681 órdenes post-cutoff a migrar

| Empresa | Órdenes | Total PEN |
|---------|---------|-----------|
| Unaluka.com | 206 | S/ 212,753.75 |
| Unaluka Global | 176 | S/ 249,427.57 |
| Aztra | 175 | S/ 20,878.10 |
| Aztra Stock | 124 | S/ 11,960.30 |
| **TOTAL** | **681** | **S/ 495,019.72** |

### Hallazgo crítico: Import Cutoff
- **Unaluka.com / Unaluka Global:** Excel se actualizó por última vez el **9 de marzo 2026 ~14:17**
- **Aztra:** Sync continuó hasta el **21 de marzo 2026**
- Resultado: 13 días de operación sin migrar para UL/UG

---

## 3. ITEMS: Qué existe en NocoDB que NO está en ERP

### Volumen
| Categoría | Items | Acción |
|-----------|-------|--------|
| Ya en ERP | 2,213 | -- |
| **Genuinos 2026 (fecha ingreso + fecha compra = 2026)** | **683** | MIGRAR |
| **Sin fechas (pipeline temprano)** | **780** | REVISAR — probablemente genuinos |
| 2025 historical (fecha ingreso 2025, created_at 2026) | 1,434 | NO MIGRAR |

### Los 683 items genuinos
- Todos de órdenes con Fecha_Ingreso >= 2026-01-01
- Tienen Fecha_Comprado en 2026 cuando aplica
- Productos típicos: iPads, AirPods, iPhones, relojes Casio — e-commerce normal
- 143 sin SKU asignado (pipeline temprano)
- 130 sin Estado_Compra (recién ingresados)
- Reference codes con prefijo `DSK-` (generados por DeepSeek)

### Los 780 items por revisar
- Todos con Cancelado='Activo' (no cancelados)
- 505 tienen orden vinculada, 275 no
- Todos tienen C_digo_de_Compra pero ninguno tiene Reference_code
- Probablemente genuinos 2026 en etapas tempranas del pipeline

---

## 4. PAYMENTS: Gap total (408 en NocoDB, 0 en ERP)

El Excel "Métodos de Pago" solo llegaba hasta junio 2025. NocoDB tiene **408 pagos de 2026**.

| Métrica | Valor |
|---------|-------|
| Total pagos | 408 |
| Total monto | S/ 387,471.81 |
| Validados | 281 |
| Pendientes | 118 |
| Rechazados | 5 |
| Con orden vinculada | 348 |
| Huérfanos (sin orden) | 60 |

### Métodos de pago
| Método | Count |
|--------|-------|
| TI (Transferencia) | 171 |
| Mercado Pago | 93 |
| COD (Contra Entrega) | 47 |
| POS | 45 |
| Otros (MP, Alignet VISA, Depósito, Yape, Plin) | 52 |

### Challenge de linkeo
NocoDB usa `UP10xxxxx` (formula: UP + 1000000 + Id) vs ERP usa `UP1xxxx` (del Excel original). Los IDs no coinciden directamente — hay que usar el FK interno de NocoDB `nc_supm___ERP - Pagos_id` para vincular pagos → órdenes → mapear al ERP.

---

## 5. CLIENTES: 3,703 vinculados a 2026 sin migrar

| Sistema | Clientes |
|---------|----------|
| NocoDB total | 19,522 |
| ERP total | 2,262 |
| En ambos (por DNI) | 2,052 |
| Solo NocoDB | 17,390 |
| Solo ERP (Excel-only) | 210 |
| **NocoDB-only vinculados a 2026** | **3,703** |

Solo necesitamos migrar los 3,703 que tienen órdenes 2026 en NocoDB.

---

## 6. SEGUIMIENTO / TRACKINGS: 733 NocoDB-only

| Métrica | Valor |
|---------|-------|
| NocoDB Item Seguimiento 2026 | 2,312 (por Fecha_Compra) |
| Match con ERP trackings | 1,117 |
| Solo NocoDB | **733** |
| Solo ERP (de Shipment Control Excel) | 810 |
| Total USD en trackings NocoDB | $390,897.58 |

NocoDB tiene data adicional que Excel no: Tarjeta, Comprador, Viajero (384 records), Estado_de_Embarque, Estado_Almacen_Nacional.

---

## 7. DATA QUALITY ISSUES EN NocoDB (16 tipos)

### Severidad ALTA

| # | Issue | Rows | Detalle |
|---|-------|------|---------|
| 1 | **Multi-SKU concatenación** | 269 | SKUs separados por " / " en un solo campo (ej: "BE00005 / UG13295 / UG13296") |
| 2 | **SKU = '/' placeholder** | 157 | Producto "The Ordinary Salicylic Acid" con SKU = "/" y nombre en campo Order_ID (column shift) |
| 3 | **Duplicate DSK- purchase codes** | 1,345 rows (641 códigos) | Colisión de hash DeepSeek — DSK-XXXXXXXXXXXX no es único |
| 4 | **ASINs como barcodes** | 167 | Amazon ASINs (B0...) almacenados en campo Código de Barras |

### Severidad MEDIA

| # | Issue | Rows | Detalle |
|---|-------|------|---------|
| 5 | **'false' en barcode** | 40 | Boolean-to-string cast bug |
| 6 | **SKUs internos en barcode** | 26 | UL/UG codes en campo barcode |
| 7 | **Empty string '' en barcode** | 587 | Debería ser NULL |
| 8 | **Estado case/accent variants** | ~160 | "En Tránsito" vs "En tránsito" vs "En transito" |
| 9 | **Cancelado='Cancelado' pero Estado activo** | 531 | Estado nunca actualizado al cancelar |
| 10 | **Costo unitario <= 0** | 4,230 | 13% sin costo cotizado |
| 11 | **Cantidad negativa** | 539 | Reversals/créditos no flaggeados |
| 12 | **Venta S/ negativa** | 1,490 | Idem — entries contables |

### Severidad BAJA

| # | Issue | Rows | Detalle |
|---|-------|------|---------|
| 13 | **Ghost rows (completamente vacíos)** | 4 | IDs 9755, 9843-9845 — accidentales |
| 14 | **Empresa naming inconsistente** | ~6 variantes | SALTALTO SAC vs SALTALTO S.A.C vs Aztra vs Aztra Stock |
| 15 | **Fecha 1899-12-30** | 25 | Excel zero-date bug en Fecha_Limite_Cliente |
| 16 | **Fecha_Comprado en 2023** | 10 | Items creados 2026 con fecha compra 2023 (backdated) |

---

## 8. VALIDACIÓN CRUZADA DE FECHAS (regla anti-falsos-2026)

### Metodología aplicada
Para cada registro NocoDB con `created_at` en 2026, se validaron MÚLTIPLES campos:

| Campo de validación | Propósito |
|---------------------|-----------|
| `created_at` | Fecha de creación del row en NocoDB |
| `Fecha_Ingreso_de_Pedido_Status` | Fecha real de ingreso del pedido |
| `Fecha_Comprado` | Fecha de compra al proveedor |
| `Fecha_Compra_Confirmada` | Fecha de confirmación de compra |
| `Empresa` | Verificar que no sea test/ghost |
| Orden vinculada | Verificar que tenga orden padre |

### Resultados de la validación cruzada

| Escenario | Rows | Clasificación |
|-----------|------|---------------|
| created_at=2026 AND fecha_ingreso=2026 | ~4,000 | **2026 REAL** |
| created_at=2026 AND fecha_ingreso=2025 | ~1,434 | **FALSO 2026** (batch import) |
| created_at=2026 AND fecha_ingreso=NULL | ~780 | **PROBABLE 2026** (pipeline temprano) |
| created_at=2026 AND fecha_comprado=2023 | 10 | **SOSPECHOSO** (investigar) |

---

## 9. PLAN DE MIGRACIÓN COMPLEMENTARIA (NocoDB → ERP)

### Principios
1. Solo data 2026 REAL (validada con múltiples campos)
2. NO duplicar lo que ya vino de Excel
3. Limpiar data quality issues ANTES de migrar
4. Mantener trazabilidad NocoDB ID → ERP ID

### Fases propuestas

#### FASE A: Limpieza pre-migración (en DataFrame, no tocar NocoDB)
- [ ] Normalizar Estados (case/accent variants → canonical)
- [ ] Separar multi-SKU (269 rows → rows individuales)
- [ ] Limpiar barcodes (ASINs → campo separado, false → NULL, '' → NULL)
- [ ] Filtrar ghost rows (4)
- [ ] Resolver duplicados DSK- (641 códigos — regenerar o deduplicar)
- [ ] Normalizar Empresa → company_brand enum
- [ ] Marcar reversals (cantidad negativa) como cancelled

#### FASE B: Migrar clientes y direcciones nuevas
- [ ] Extraer 3,703 clientes NocoDB-only vinculados a 2026 orders
- [ ] Dedup contra ERP existente (por DNI)
- [ ] INSERT nuevos clientes (~1,500-2,000 después de dedup)
- [ ] Migrar direcciones asociadas

#### FASE C: Migrar 695 órdenes post-cutoff
- [ ] 681 post-cutoff (Mar 10-22) + 14 manuales Mar 9 tarde
- [ ] Mapear: NocoDB Empresa → company_brand + legal_entity_id
- [ ] Preservar order_number (UP10##### format de NocoDB)
- [ ] Vincular client_id y address_id
- [ ] Verificar no duplicados con 129 Shopify orders

#### FASE D: Migrar ~683-1,463 items nuevos
- [ ] 683 confirmados + 780 por revisar (conservador: solo 683)
- [ ] Aplicar limpieza de FASE A
- [ ] Vincular a orders migrados en FASE C
- [ ] Mapear status, division, categorías

#### FASE E: Migrar 408 payments
- [ ] Vincular a orders (via NocoDB FK chain, NO por order_number directo)
- [ ] Mapear método de pago → enum
- [ ] Resolver 60 huérfanos

#### FASE F: Enriquecer trackings existentes + agregar 733 nuevos
- [ ] 733 trackings NocoDB-only → INSERT
- [ ] Enriquecer 1,117 existentes con campos NocoDB-only (Tarjeta, Comprador, Viajero)

#### FASE G: Validación final
- [ ] Cross-check totales financieros
- [ ] FK integrity
- [ ] Spot check 10 órdenes end-to-end

### Estimaciones de volumen post-migración

| Tabla | ERP actual | + NocoDB | Total esperado |
|-------|-----------|----------|----------------|
| clients | 2,262 | +1,500-2,000 | ~4,000 |
| addresses | 2,137 | +1,000-1,500 | ~3,500 |
| orders | 2,579 | +695 | ~3,274 |
| order_items | 2,974 | +683-1,463 | ~3,657-4,437 |
| payments | 0 | +408 | 408 |
| trackings | 2,961 | +733 | ~3,694 |

---

## 10. RIESGOS Y DECISIONES PENDIENTES

| # | Riesgo/Decisión | Impacto | Recomendación |
|---|-----------------|---------|---------------|
| 1 | **Order number format mismatch** (UP10##### vs UP#####) | Alto | Decidir: usar formato NocoDB o normalizar al formato Excel |
| 2 | **129 Shopify orders potencialmente duplicados** | Medio | Cruzar por Shopify order ID antes de migrar |
| 3 | **780 items sin fecha** | Medio | Incluir si tienen orden vinculada 2026, excluir si no |
| 4 | **641 duplicate DSK- codes** | Alto | No usar como PK/unique — usar NocoDB ID como referencia |
| 5 | **Pagos huérfanos (60)** | Bajo | Migrar con order_id=NULL, investigar después |
| 6 | **Empresa "Aztra Stock" vs "Aztra"** | Bajo | Unificar como company='Aztra', sale_type='Stock' |

---

*Auditoría ejecutada 2026-03-22 con 4 subagentes paralelos contra NocoDB PostgreSQL PROD.*
*Validación cruzada: created_at + fecha_ingreso + fecha_compra + empresa + orden vinculada.*
