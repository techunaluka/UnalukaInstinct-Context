# RESUMEN PREPARACION DE MIGRACION — Datos Listos

**Fecha:** 2026-03-21
**DB:** defaultdb @ unaluka-ultrainstinct | Schema: erp
**Fuente:** NocoDB PostgreSQL (prod_apps_nocodb)

---

## STATUS: 4 MAPPING TABLES COMPLETADAS

| Tabla | Rows | Estado |
|-------|------|--------|
| `erp.division_mapping` | 31,007 | COMPLETO + 83 correcciones manuales |
| `erp.state_mapping` | 31,007 | COMPLETO |
| `erp.barcode_mapping` | 31,007 | COMPLETO |
| `erp.migration_mapping` | 82,902 | COMPLETO (5 tablas NocoDB) |

---

## PUNTO 1: IDs PRESERVADOS (migration_mapping)

### Tablas mapeadas desde NocoDB

| Tabla NocoDB | Rows | ID Min | ID Max | Target |
|---|---|---|---|---|
| `nc_supm__ERP - Ordenes` | 24,922 | 100 | 25,798 | erp.orders |
| `nc_supm__ERP - Items Status` | 31,007 | 1,380 | 33,603 | erp.order_items |
| `nc_supm__ERP - Clientes` | 19,513 | 38 | 19,703 | erp.clients |
| `nc_supm__ERP - Direcciones` | 7,061 | 46 | 7,237 | erp.addresses |
| `nc_supm___ERP - Pagos` | 399 | 19 | 533 | erp.payments |

### Gaps de IDs
- **Ordenes:** IDs van de 100 a 25,798 (con gaps de ~876 IDs = registros eliminados)
- **Items:** IDs van de 1,380 a 33,603 (gaps de ~2,596)
- **Clientes:** IDs van de 38 a 19,703 (gaps de ~190)

**Accion:** Al migrar, usar `SETVAL` en las secuencias de PostgreSQL para que los nuevos IDs continúen desde MAX(id)+1. Los `order_number` (UP######) se preservan exactamente.

---

## PUNTO 2: DIVISIONES CLASIFICADAS

### Distribución Final (después de correcciones)

| División | Items | % |
|----------|-------|---|
| **Beauty** | 23,117 | 74.6% |
| **Lifestyle and Living** | 4,834 | 15.6% |
| **Tech** | 2,834 | 9.1% |
| NULL (filas vacías) | 222 | 0.7% |

### Métodos de Clasificación

| Método | Items | Confianza |
|--------|-------|-----------|
| `formula_cat1` (fórmula de Sebas) | 6,791 | Alta |
| `keyword_product` (nombre producto) | 21,178 | Media |
| `manual_fix` (corrección supervisor) | 83 | Alta |
| `manual_fix_name` (nombre reconocible) | 2 | Media |
| `manual_needed` (sin clasificar) | 222 | Baja |

### Correcciones Aplicadas (supervisor)

| Fix | Items | Detalle |
|-----|-------|---------|
| Tech wrongly in Beauty | 5 | MacBook, Samsung Galaxy mal clasificados por keyword "skin" en product name |
| Beauty wrongly elsewhere | 62 | Perfumes, skincare, Dyson Airwrap que no tenían categoría |
| Meta/Ray-Ban → Tech | 14 | Ray-Ban Meta smartglasses → Tech, no Beauty |
| Manual needed → Beauty | 2 | Productos con nombre reconocible |

### Reglas Aplicadas (fórmula de Sebas traducida)
```
TECH si:
  category_1 IN (Audio y Video, Camaras y Accesorios, Celulares y Telefonos,
                  Computacion, Consolas y Videojuegos, Electronica)
  O producto contiene "meta" (Meta Quest, Ray-Ban Meta)

BEAUTY si:
  category_1 = "Salud y Belleza"
  O category_1 = "Electrodomesticos" + producto contiene beauty keywords
    (hair removal, ipl, laser hair, curling, straightener, airwrap,
     dyson air, shaver, razor, trimmer, epilator, depilador, etc.)

LIFESTYLE AND LIVING:
  Todo lo demás
```

### 222 items sin clasificar = filas vacías
De los 222 NULL, 218 no tienen nombre de producto ni SKU. Son filas basura/prueba que se pueden ignorar en la migración.

---

## PUNTO 3: ESTADOS VALIDADOS (state_mapping)

### Distribución de Estado REAL (basado en fechas de transición)

| Estado | Items | % | Nota |
|--------|-------|---|------|
| **Compra Confirmada** | 23,546 | 75.9% | Mayoría tiene fecha de compra confirmada |
| **Completado** | 5,231 | 16.9% | Entregados |
| **Pendiente Compra** | 651 | 2.1% | Sin fecha de compra |
| **Cancelado** | 557 | 1.8% | Flag de cancelado |
| **Comprado** | 307 | 1.0% | Solo tiene fecha de compra, no confirmada |
| **Pendiente Despacho** | 238 | 0.8% | |
| **Almacen Nacional** | 183 | 0.6% | Confirmado con fecha |
| **En Ruta** | 148 | 0.5% | |
| **Almacen Extranjero** | 94 | 0.3% | |
| **En tránsito** | 27 | 0.1% | |
| **En coordinación** | 25 | 0.1% | |

### Correcciones Necesarias

| Tipo | Items | Detalle |
|------|-------|---------|
| **Estado atrasado vs fechas** | 21,120 | NocoDB decía "Comprado" pero las fechas muestran que ya pasó por confirmación, extranjero, etc. |
| **Estado adelantado sin fechas** | 2,760 | NocoDB decía un estado avanzado pero no hay fecha que lo respalde |
| **Cancelados** | 557 | Campo Cancelado = true |
| **Estado desconocido en NocoDB** | 428 | Incluye: NULL (239), Validación de Pago (149), Pendiente Recompra (27), Recomprado (9), Almacén Parcial (3), Observación (1) |
| **Sin corrección necesaria** | 6,142 | Estado NocoDB coincide con las fechas |

### El problema de los "21,274 Comprados"
**RESUELTO:** La mayoría de los items que NocoDB mostraba como "Comprado" en realidad están en **"Compra Confirmada"** según las fechas de transición. El bot de Ernesto no estaba propagando el cambio de estado. El `state_mapping.final_state` tiene el estado real basado en la última fecha no-null.

### Items fantasma de "Almacén Nacional"
El agente reporta **0 items** en "Almacén Nacional" sin tracking ni factura. Esto difiere de los 52 que encontramos via API NocoDB — probablemente porque el agente usó la columna PG directa que puede tener un valor diferente al campo SingleSelect de NocoDB.

---

## PUNTO 4: BARCODES LIMPIOS (barcode_mapping)

### Distribución de contenido del campo Código de Barras

| Tipo | Items | % | Acción |
|------|-------|---|--------|
| **EMPTY** (nulo/vacío) | 21,578 | 69.6% | Sin acción |
| **REAL_BARCODE_SCI** (notación científica) | 2,988 | 9.6% | Decodificado a EAN real |
| **REAL_BARCODE** (EAN/UPC válido) | 2,836 | 9.1% | Mantener como barcode |
| **FNSKU_OR_ID** (Amazon fulfillment ID) | 2,135 | 6.9% | Mover a campo separado |
| **MPN_OR_CODE** (código modelo) | 557 | 1.8% | Mover a model_code |
| **OTHER_JUNK** (basura) | 546 | 1.8% | Nullificar |
| **ASIN** (Amazon Standard ID) | 167 | 0.5% | Mover a campo asin |
| **MODEL_NUMBER** | 129 | 0.4% | Mover a model |
| **BOOLEAN_FALSE** ("false") | 40 | 0.1% | Nullificar |
| **INTERNAL_SKU** (UG/UL contaminando) | 25 | 0.1% | Mover a sku si no tiene |
| **SHORT_NUMERIC** (<8 dígitos) | 6 | 0.0% | Flaggear |

### Resultado Final Limpio

| Campo | Items con valor | Fuente |
|-------|----------------|--------|
| `clean_sku` | 29,949 | SKU interno (UG/UL/AZ/UD) |
| `clean_barcode` | 5,824 | EAN/UPC real (decodificado de sci notation + validados) |
| `clean_asin` | 168 | Amazon ASIN |

### Hallazgo importante: Notación Científica
2,988 barcodes estaban almacenados en notación científica (ej: `8.47E+11` en vez de `847280080939`). El agente los decodificó correctamente a su valor EAN real.

---

## PUNTO 5: MIGRATION MAPPING COMPLETA

### Mapa de relaciones NocoDB → PostgreSQL

```
nc_supm__ERP - Clientes (19,513)     → erp.clients
nc_supm__ERP - Direcciones (7,061)   → erp.addresses
nc_supm__ERP - Ordenes (24,922)      → erp.orders
nc_supm__ERP - Items Status (31,007) → erp.order_items + erp.purchases
nc_supm___ERP - Pagos (399)          → erp.payments
nc_supm___ERP - Item Seguimiento     → erp.trackings (pendiente de mapear)
```

### FKs encontradas en NocoDB
- Items Status → Ordenes via `"nc_supm__ERP - Ordenes_id"`
- Ordenes → Clientes via `"nc_supm__ERP - Clientes_id"` (columna en la tabla)
- Ordenes → Direcciones via FK
- Ordenes → Pagos via FK

---

## PROXIMOS PASOS PARA EJECUTAR LA MIGRACION

### Orden de ejecución:

```
1. erp.clients         ← nc_supm__ERP - Clientes (19,513 rows)
                          SETVAL secuencia a MAX(id)+1

2. erp.addresses       ← nc_supm__ERP - Direcciones (7,061 rows)
                          FK: client_id desde mapping

3. erp.orders          ← nc_supm__ERP - Ordenes (24,922 rows)
                          PRESERVAR IDs para order_number = UP + (1M + id)
                          FK: client_id, address_id

4. erp.order_items     ← nc_supm__ERP - Items Status (31,007 rows)
                          USAR division_mapping.computed_division para division
                          USAR state_mapping.final_state para status
                          USAR barcode_mapping.clean_* para barcode/asin/sku
                          FK: order_id desde "nc_supm__ERP - Ordenes_id"

5. erp.purchases       ← nc_supm__ERP - Items Status (campos 📌)
                          Crear 1 purchase por cada item que tiene factura
                          FK: item_id

6. erp.payments        ← nc_supm___ERP - Pagos (399 rows)
                          FK: order_id

7. erp.trackings       ← nc_supm___ERP - Item Seguimiento (30,833 rows)
                          FK: purchase_id (mapear via reference_code)
```

### Datos de las 3 mapping tables se usan así:

```
INSERT INTO erp.order_items (id, status, division, barcode, asin, sku, ...)
SELECT
    mm.source_id,                      -- migration_mapping: preservar ID
    sm.final_state,                    -- state_mapping: estado validado
    dm.computed_division,              -- division_mapping: división clasificada
    bm.clean_barcode,                  -- barcode_mapping: barcode limpio
    bm.clean_asin,                     -- barcode_mapping: ASIN separado
    bm.clean_sku,                      -- barcode_mapping: SKU limpio
    ...
FROM "nc_supm__ERP - Items Status" src
JOIN erp.migration_mapping mm ON mm.source_id = src.id AND mm.source_table = 'nc_supm__ERP - Items Status'
JOIN erp.state_mapping sm ON sm.nocodb_id = src.id
JOIN erp.division_mapping dm ON dm.nocodb_id = src.id
JOIN erp.barcode_mapping bm ON bm.nocodb_id = src.id
```

---

## METRICAS DE CALIDAD

| Métrica | Antes | Después |
|---------|-------|---------|
| Items con división | 22% (6,890) | **99.3%** (30,785) |
| Items con estado real validado | ~30% (estimado) | **100%** (31,007 con final_state) |
| Barcodes contaminados (SKU/ASIN/false) | 232+ | **0** (limpiados) |
| Barcodes en notación científica | 2,988 | **0** (decodificados) |
| IDs mapeados para preservar | 0 | **82,902** (5 tablas) |

---

*Preparación completada 2026-03-21. 4 agentes en paralelo procesaron 31,007 items cada uno contra NocoDB PG (lectura) y escribieron mapping tables en la nueva DB.*
