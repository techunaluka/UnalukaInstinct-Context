# ANALISIS TOTAL: Google Sheets → Base de Datos Unificada

**Fecha:** 2026-03-21
**Fuente:** 25 archivos Excel (212 MB, 342 hojas) + NocoDB actual (39 tablas, 113K+ registros)
**Objetivo:** Diseñar base de datos unificada para todos los procesos de Unaluka Group

---

## 1. INVENTARIO COMPLETO DE SHEETS

### 25 archivos / 342 hojas / 212 MB

| # | Archivo | MB | Hojas | Dominio |
|---|---------|-----|-------|---------|
| 1 | Compras Internacional 2025 | 31 | 23 | Compras internacionales — lifecycle completo |
| 2 | Shipment Control 2025 | 41 | 34 | Control de embarques — WHR, consignatarios, Alexim |
| 3 | Avance de Ventas BD | 34 | 25 | Ventas — consolidado, metas, comisiones, pagos |
| 4 | Envios Unaluka y Aztra 2025 | 22 | 29 | Despacho nacional — última milla, couriers |
| 5 | Code Library 2025 | 20 | 17 | SKU master — productos, trackings, Odoo uploads |
| 6 | Compras Stock | 13 | 24 | Compras de stock — Aztra, dropshipping, márgenes |
| 7 | Incidencias Grupo Unaluka | 11 | 12 | Incidencias — reclamos, penalidades, reembolsos |
| 8 | Compras Stock Aztra 2025 | 9 | 14 | Compras stock Aztra — solicitudes, registros |
| 9 | Compras Internacional 2026 | 7 | 14 | Compras intl 2026 — misma estructura que 2025 |
| 10 | Status Stock 2025 | 6 | 21 | Status stock — ventas MKP, equivalencias SKU |
| 11 | Unaluka.com Pricing Intl | 4 | 10 | Pricing multicanal — márgenes, comisiones MKP |
| 12 | Status Internacional 2025 | 4 | 8 | Status intl — timeline de estados, KPIs |
| 13 | Liquidacion Couriers 2025 | 3 | 15 | Liquidación — Alexim, Firstclass, canal rojo |
| 14 | Compras Internas | 2 | 8 | Compras internas — empleados, PI orders |
| 15 | Datos Importacion | 2 | 4 | Formulario consignatarios — DNI, direcciones |
| 16 | Inventario Grupo | 2 | 43 | Inventario semanal — conteos, merma, fulfillment |
| 17 | Requerimientos Oficina | 1 | 4 | Requerimientos — supplies, OF orders |
| 18 | Metas 2025 | 1 | 14 | Metas — comisiones, targets diarios/mensuales |
| 19-20 | Unaluka Global Pricing (×2) | 1 | 7 | Pricing modelo — márgenes por categoría |
| 21 | Pagos viajeros | 0.2 | 3 | Pagos a viajeros — VJ codes |
| 22 | Categorias finales 2026 | 0.06 | 2 | Taxonomía — Division→Cat1→Cat2→Cat3→Cat4 |
| 23 | Compras locales/recompra | 0.06 | 1 | Recompras locales — COL codes |
| 24 | Solicitud pago viajero | 0.05 | 3 | Solicitudes viajero — Google Forms |

---

## 2. IDENTIFICADORES CLAVE (Keys del Ecosistema)

### Prefijos de Ordenes

| Prefijo | Significado | Ejemplo | Origen |
|---------|-------------|---------|--------|
| **UP** | Pedido cliente (Unaluka Pedido) | UP15983 | Status Internacional, MATRIZ, Envios |
| **AZ** | Orden stock Aztra | AZ00209 | Status Stock |
| **PI** | Pedido interno (empleados) | PI1054 | Compras Internas |
| **OF** | Requerimiento oficina | OF01118 | Requerimientos Oficina |
| **AR** | Solicitud de stock (requerimiento) | AR00035 | Compras Stock — Solicitud |
| **COL** | Compra local/recompra | COL00001 | Compras locales |
| **VJ** | Pago a viajero | VJ00001 | Solicitud pago viajero |
| **PAGV** | Pago viajero (alt) | PAGV00001 | Pagos viajeros |
| **OLV** | Código de envío (Olva) | OLV_0016 | Envios |
| **ALX** | Documento transporte Alexim | ALX244124379 | Liquidación, Shipment |
| **WR** | Warehouse Receipt | WR0870957 | Shipment Control — WHR |

### Prefijos de SKUs

| Prefijo | Brand/Tipo | Ejemplo |
|---------|------------|---------|
| **UL** | Unaluka Legacy (stock) | UL00001 |
| **UG** | Unaluka Global (intl on-demand) | UG10819 |
| **UD** | Unaluka.com (intl web) | UD00698 |
| **UF** | Unaluka Former/legacy | UF04969 |
| **AZ** | Aztra (stock beauty) | AZ00209 |
| **AD** | Aztra Deals (intl) | AD00150 |

### El Código de Compra

- **Formato:** 6 caracteres alfanuméricos (KFLEEE, IMLGED)
- **Generación:** Encoding numérico-a-letras (tabla en hoja "Info")
- **Unicidad:** UNICO por línea de compra
- **Relación:** N códigos de compra → 1 pedido (UP)
- **Es la columna JOIN universal** entre compras, seguimiento, embarque, despacho

---

## 3. FLUJO COMPLETO DE LA OPERACION (reconstruido de los 25 sheets)

```
═══════════════════════════════════════════════════════════════════
FASE 1: VENTA
═══════════════════════════════════════════════════════════════════
  Sheets: Status Internacional, Avance de Ventas, Status Stock

  Cliente compra → Se genera UP#####
  → Vendedor asignado (UL4, UL5, UL18...)
  → Se valida pago (Adelanto/Total)
  → Se asigna tipo: Internacional | Stock | Local
  → Categorías (Division → Cat1-4)
  → Se cotiza (pricing engine: costo + margen + canal)

═══════════════════════════════════════════════════════════════════
FASE 2: COMPRA (solo Internacional)
═══════════════════════════════════════════════════════════════════
  Sheets: Compras Internacional 2025/2026, DataCompras

  Comprador (UL9, UL12) compra en Amazon/eBay/Nike/etc
  → Se genera Código de Compra (6-char)
  → Se registra: factura, tarjeta, email, tienda, tracking USA
  → Costos: subtotal + taxes + shipping + extras - descuento
  → Puede generar On Hold (sobrecosto, sin stock proveedor)
  → Puede generar Recompra (proveedor canceló)
    → Sheet "Por recomprar" (bot detecta cancelaciones por email)
    → Sheet "Compras locales/recompra" (compra alternativa local)

═══════════════════════════════════════════════════════════════════
FASE 2B: COMPRA STOCK
═══════════════════════════════════════════════════════════════════
  Sheets: Compras Stock, Compras Stock Aztra, Solicitud Stock

  Requerimiento (AR#####) → Solicitud de compra por lote
  → Se compra en bulk (Amazon, Sephora, etc.)
  → Cada línea tiene SKU + factura + tracking individual
  → Se trackea igual que internacional
  → Destino: Almacén (no cliente directo)

═══════════════════════════════════════════════════════════════════
FASE 3: SEGUIMIENTO INTERNACIONAL
═══════════════════════════════════════════════════════════════════
  Sheets: Compras Internacional (cols tracking), Code Library (Shipment)

  Tracking USA asignado (Amazon TBA..., UPS 1Z..., USPS 9400...)
  → Courier USA entrega en warehouse Miami (Alexim/MSL/Firstclass)
  → Se genera WHR (Warehouse Receipt: WR0870957)
  → Se valida "Coincidencia en USA" (tracking match)
  → Fecha estimada llegada USA → Fecha registro Alexim

═══════════════════════════════════════════════════════════════════
FASE 4: EMBARQUE
═══════════════════════════════════════════════════════════════════
  Sheets: Shipment Control, Embarque2025, Liquidacion Couriers

  Alexim consolida en valijas → Transport Document (ALX...)
  → Se asigna consignatario (DNI, dirección fiscal)
  → Clasificación: Permitido/Restringido
  → Embarque por vía aérea Miami → Lima
  → Canal Verde (pasa) o Canal Rojo (inspección aduanas)
    → Canal Rojo: pago de impuestos, demora adicional
  → Liquidación: flete + inspección + GOP + reparto
  → Lead time: ~7-14 días

  ALTERNATIVA: Viajero
  → Persona física trae el producto en equipaje
  → Se registra en Traveler sheet
  → Se paga via VJ/PAGV code (Pagos viajeros)
  → Ruta: Florida → Lima (mayoría) o España → Lima

═══════════════════════════════════════════════════════════════════
FASE 5: ALMACEN NACIONAL
═══════════════════════════════════════════════════════════════════
  Sheets: Inventario Grupo, Code Library (H.Stock/H.Internacional)

  Producto llega a almacén Lima
  → Se escanea con pistola (código de barras)
  → Se sube a Odoo (ERP contable)
  → Se registra SKU en Code Library
  → Inventario semanal: Stock Odoo vs Stock Físico
  → Se detecta merma, sobrantes, faltantes

═══════════════════════════════════════════════════════════════════
FASE 6: POST-VENTA
═══════════════════════════════════════════════════════════════════
  Sheets: Status Internacional (cols PV), Envios (Info Estatus)

  → Se coordina entrega con cliente
  → Se valida pago restante (si es en partes)
  → Se asigna tipo de entrega: domicilio, agencia, recojo
  → Se genera código de envío

═══════════════════════════════════════════════════════════════════
FASE 7: DESPACHO (Última Milla)
═══════════════════════════════════════════════════════════════════
  Sheets: Envios Unaluka y Aztra, Estructura Nueva

  → Picking & Packing
  → Se asigna courier: Olva, We Go, Siman, Logis Pro, Uber Flash
  → Código de Envío (OLV_0016...)
  → Se genera etiqueta + tracking nacional
  → Se despacha
  → Se envía review automático al cliente (bot)
  → Se confirma entrega con foto

═══════════════════════════════════════════════════════════════════
FASE 8: INCIDENCIAS (en cualquier punto)
═══════════════════════════════════════════════════════════════════
  Sheets: Incidencias Grupo Unaluka

  20 tipos de incidencia en 10 grupos:
  → Compras: excedentes, compra errónea, sin stock
  → Almacén USA: daños, extravío
  → Embarques: extravío, cambio dirección
  → Despacho: envío errado, no realizado
  → Proveedor: demora
  → MKP: penalidades, fallas plataforma
  → Facturación: errores

  Estados: En proceso → Gasto por aprobar → Gastos/Reembolsado

═══════════════════════════════════════════════════════════════════
FASE 9: LIQUIDACION FINANCIERA
═══════════════════════════════════════════════════════════════════
  Sheets: Liquidacion Couriers, Avance Ventas (Metodos Pago)

  → Liquidación couriers internacionales (Alexim, Firstclass, etc.)
  → Liquidación couriers nacionales (Olva, We Go)
  → Pagos de impuestos aduaneros
  → Conciliación de pagos (Yape, BCP, transferencia)
  → Cálculo de márgenes y P&L por orden
```

---

## 4. PUNTOS DE QUIEBRE CRITICOS

### 4.1 Duplicación Masiva de Datos

| Dato | Aparece en... | Consecuencia |
|------|---------------|--------------|
| Código de Compra + Estado | Compras Intl, Status Intl, Code Library, Shipment Control, Envios, Incidencias | 6+ copias del mismo dato, se desincronizan |
| SKU + Producto | Code Library, Status Stock, Inventario, Pricing, Compras Stock | Sin single source of truth |
| Cliente (DNI, nombre, tel) | Status Intl, Envios, Shipment Control, Datos Importación | Datos de cliente en 4+ sheets |
| Tracking number | Compras Intl, Code Library, Shipment Control, Envios | Tracking en 4 archivos diferentes |
| Costos (USD, PEN) | Compras Intl, Status Intl, Avance Ventas, Pricing | Cálculos duplicados con fórmulas diferentes |

### 4.2 Datos que NO Están Conectados

| Sistema A | Sistema B | Missing Link |
|-----------|-----------|-------------|
| Compras (Código de Compra) | Envios (Código de Envío) | No hay mapping directo purchase → dispatch |
| Incidencias (ID) | Compras (Código de Compra) | Link manual via "Nro de orden" texto libre |
| Pagos viajeros (VJ code) | Compras (Código de Compra) | UP embebido en campo texto "Tipo de servicio" |
| Inventario (SKU conteos) | Compras Stock (SKU comprados) | Sin reconciliación automática |
| Pricing (precios por canal) | Ventas (precio real vendido) | Sin validación de margen real vs esperado |

### 4.3 Procesos 100% Manuales que Deberían ser Automáticos

| Proceso | Cómo se hace hoy | Cómo debería ser |
|---------|-------------------|-----------------|
| Cambio de estado | Bot de Ernesto + manual | Trigger en DB al cambiar campo padre |
| Sincronizar status entre sheets | IMPORTRANGE + copiar | Foreign key + query |
| Generar código de compra | Fórmula encoding letras | Auto-increment en DB |
| Validar barcode ≠ SKU | Manual (Katy revisando 1×1) | CHECK constraint en DB |
| Detectar compra cancelada | Bot lee email Amazon | Webhook + automation |
| Asignar consignatario | Manual lookup DNI | Dropdown con validación |
| Calcular margen real | Fórmula en 3 sheets distintos | Query con JOINs |
| Inventario vs Odoo | Comparar columnas manualmente | Sync automático |

### 4.4 Hojas Basura / Duplicadas / Abandonadas

| Hoja | Archivo | Problema |
|------|---------|----------|
| Hoja 37, Hoja 110, Hoja 112 | Compras Intl 2025 | Hojas sin nombre ni propósito |
| Carlos - Ahorro | Compras Intl 2025 | Dashboard personal de 13 filas |
| Tabla dinámica 22, 74, 78, etc. | Varios | Pivots estáticos que se desactualizan |
| IMPORTRANGE sheets | Envios, Status Stock | Vacías offline, dependen de conexión |
| Estructura Nueva (OG) | Envios | Versión anterior, no borrada |
| Prueba 2.0 | Liquidación | Sheet de prueba en producción |
| Inventario DDMM (15+ snapshots) | Inventario | Snapshots históricos que deberían ser registros en DB |

---

## 5. MAPA DE ENTIDADES PARA LA BASE DE DATOS UNIFICADA

### 5.1 Entidades Principales (del negocio real)

```
CLIENTES (19,512)
DIRECCIONES (7,059)
ORDENES (~25,000 pedidos UP + AZ)
ORDER_ITEMS (~31,000 líneas)
COMPRAS/PURCHASES (~35,000 facturas)
TRACKINGS (~50,000 seguimientos)
EMBARQUES/SHIPMENTS (~500 valijas)
WAREHOUSE_RECEIPTS (~21,000 WHRs)
DESPACHOS/DISPATCHES (~13,000 envíos)
DISPATCH_ITEMS (~35,000 items por despacho)
PAGOS/PAYMENTS (~25,000)
INCIDENCIAS (~2,000)
PRODUCTOS/SKU_MASTER (~3,000 SKUs)
```

### 5.2 Entidades de Soporte

```
CONSIGNATARIOS (~5,000 DNIs registrados)
VIAJEROS + PAGOS_VIAJEROS (~2,000 viajes + 1,000 pagos)
LIQUIDACIONES_COURIER (~6,000 documentos de transporte)
IMPUESTOS_ADUANA (~150 pagos de impuestos)
REQUERIMIENTOS_STOCK (~800 solicitudes AR)
INVENTARIO_SNAPSHOTS (~900 conteos semanales)
MERMA (~1,000 registros)
CATEGORIAS (2,003 hojas de categoría)
PRICING_RULES (~10,000 reglas por SKU×canal)
COMISIONES_MKP (tablas por marketplace)
METAS_VENDEDOR (~900 registros mes×vendedor)
REQUERIMIENTOS_OFICINA (~1,900 OF orders)
COMPRAS_INTERNAS (~800 PI orders)
COMPRAS_LOCALES (~35 COL orders)
```

### 5.3 Entidades Nuevas (no existen en ningún sheet)

```
AUDIT_LOG — Historial de cambios de estado (hoy: sheet TimeStamp)
CANAL_ROJO — Tracking de inspecciones aduaneras (hoy: dentro de Liquidación)
REVIEWS — Reviews post-entrega (hoy: dentro de Envios)
RECONCILIACION — Cuadre Odoo vs físico (hoy: columnas en Inventario)
```

---

## 6. RELACION SHEETS → TABLAS DE BASE DE DATOS

### Mapeo: De dónde viene cada tabla

| Tabla DB | Sheets Fuente | Campos Clave |
|----------|---------------|-------------|
| **ORDERS** | Status Intl (Status2025), Avance Ventas (Status), Status Stock (Stock2025) | UP/AZ number, vendedor, canal, empresa, total, pago |
| **ORDER_ITEMS** | Compras Intl (Internacional cols 0-68), Status Intl (Status2025 cols 0-88) | Código compra, SKU, producto, qty, costos USD/PEN, estado |
| **PURCHASES** | Compras Intl (cols 📌), DataCompras, Compras Stock (Aztra 2025) | Factura, tarjeta, email, tienda, costos, comprador, on_hold |
| **TRACKINGS** | Code Library (Shipment), Compras Intl (Embarque2025), Shipment Control (Shipment) | Tracking number, WHR, carrier, fechas, peso, serial |
| **SHIPMENTS** | Shipment Control (Shipment main), Liquidacion (Alexim) | Transport doc, ETA/ETD, canal verde/rojo, consignatario |
| **WAREHOUSE_RECEIPTS** | Shipment Control (WHR sheet — 21,493 rows) | WHR code, status, tracking, peso, consignee |
| **DISPATCHES** | Envios (Estructura Nueva — 12,765 rows), Envios Olva | Código envío, courier, tracking, estado, fechas |
| **DISPATCH_ITEMS** | Envios (Estructura Nueva cols V-W: Código Compra + SKU) | Item + cantidad por despacho |
| **PAYMENTS** | Avance Ventas (Metodos de Pago — 7,637 rows) | UP, monto, método, banco, tipo abono |
| **INCIDENTS** | Incidencias (Total 2025 — 1,098 rows + Reclamos + Penalidades) | Tipo, valor, estado, orden |
| **SKU_MASTER** | Code Library (H.Stock — 2,879), Status Stock (BD Stock) | SKU, producto, ASIN, barcode, categorías, costo |
| **CONSIGNEES** | Shipment Control (ConsignatariosUL — 4,465 + ConsignatariosAztra — 1,000) | DNI, RUC, dirección, habilitado |
| **IMPORT_FORMS** | Datos Importación (6,181 responses) | DNI, dirección, Google Forms |
| **TRAVELERS** | Shipment Control (Traveler — 1,361), Pagos Viajeros | Viajero, ruta, comisión, productos |
| **COURIER_SETTLEMENTS** | Liquidación (Alexim — 5,425 + otros) | Transport doc, flete, GOP, reparto, estado pago |
| **CUSTOMS_TAXES** | Liquidación (Pagos Impuestos — 138, Canal Rojo — 998) | DAM, monto, canal, guía |
| **STOCK_REQUESTS** | Compras Stock (Solicitud — 831), Aztra (Solicitud — 352) | AR code, SKU, qty requerida/comprada/pendiente |
| **INVENTORY** | Inventario (Stock — 220 rows × 27 cols con conteos semanales) | SKU, conteo semanal, diff Odoo vs físico |
| **CATEGORIES** | Categorías finales 2026 (2,003 rows, 5 niveles) | Division → Cat1 → Cat2 → Cat3 → Cat4 |
| **PRICING_RULES** | Pricing Intl (5 sheets × ~2,000 SKUs × 6 canales) | SKU, canal, margen%, precio final |
| **SALES_TARGETS** | Metas 2025 (targets diarios por vendedor×marca×categoría) | Vendedor, meta mensual, canal, comisión |

---

## 7. CAMPOS UNIVERSALES (columnas que aparecen en 3+ archivos)

| Campo | Sheets donde aparece | Debería vivir en... |
|-------|---------------------|---------------------|
| Numero de Pedido (UP) | 15+ sheets | ORDERS.order_number |
| Codigo de Compra | 12+ sheets | ORDER_ITEMS.reference_code |
| SKU | 10+ sheets | SKU_MASTER.sku (FK en items) |
| DNI | 8+ sheets | CLIENTS.document_number |
| Estado | 8+ sheets (¡con nombres diferentes!) | Cada tabla tiene su propio estado |
| Canal de Venta | 7+ sheets | ORDERS.sales_channel |
| Vendedor | 6+ sheets | ORDERS.seller |
| Tracking | 6+ sheets | TRACKINGS.tracking_number |
| Empresa | 6+ sheets | ORDERS.company |
| Total $ / Total S/ | 6+ sheets | Calculado, no duplicado |
| Categorías 1-4 | 5+ sheets | ORDER_ITEMS.category (FK a CATEGORIES) |

---

## 8. ESTADOS UNIFICADOS (consolidado de todos los sheets)

### Status Internacional (16 estados + branches)

```
Validación de Pago
  → Pendiente Compra
    → Comprado
      → Recompra (si falla) → Comprado
      → Compra Confirmada
        → Almacén Extranjero (USA)
          → En tránsito
            → Canal Rojo (aduana) → resuelto → continúa
            → Almacén Parcial
              → Almacén Nacional
                → En Coordinación
                  → Validación Restante
                    → Facturado
                      → Despacho
                        → En Ruta
                          → Completado

Branches: Cancelado (cualquier punto), Observación, Devuelto
```

### Status Stock (4 estados)

```
Entregado | Por enviar | Pendiente de Pago | Cancelado
```

### Status Compras Stock (9 estados)

```
Comprado → Almacén USA → Embarcado → Almacén → Match a Pedido
Branches: Cancelado, Merma, Open Box, Sobrante
```

---

## 9. ANALISIS DE VOLUMETRIA

### Datos actuales (2024-2026)

| Entidad | Registros | Crecimiento/mes |
|---------|-----------|-----------------|
| Órdenes (UP+AZ) | ~25,000 | ~1,000-1,500/mes |
| Items (líneas de pedido) | ~31,000 | ~1,500/mes |
| Compras/facturas | ~35,000 | ~2,000/mes |
| Trackings | ~50,000 | ~3,000/mes |
| WHRs | ~21,000 | ~1,500/mes |
| Despachos | ~13,000 | ~800/mes |
| Clientes | ~19,500 | ~500/mes |
| SKUs registrados | ~16,000 (intl) + 3,000 (stock) | ~500/mes |
| Incidencias | ~1,100/año | ~100/mes |
| Liquidaciones courier | ~6,000/año | ~500/mes |

### Proyección a 1 año

```
Órdenes:   ~40,000
Items:     ~50,000
Trackings: ~85,000
WHRs:      ~40,000
Total registros: ~300,000+
```

NocoDB puede manejar esto sin problemas. El cuello de botella actual es la **tabla de 181 columnas**, no el volumen.

---

## 10. PROPUESTA INTEGRADA: SHEETS + NOCODB → BACKEND UNICO

### 10.1 Lo que existe en Sheets pero NO en NocoDB

| Proceso | Sheet | Existe en NocoDB? | Acción |
|---------|-------|-------------------|--------|
| Pricing multicanal | Pricing Intl (5 sheets × 6 canales) | NO | Crear tabla PRICING_RULES |
| Metas de vendedor | Metas 2025 (14 sheets) | Parcial (tabla Meta) | Expandir |
| Liquidación couriers | Liquidación (15 sheets) | NO | Crear tabla COURIER_SETTLEMENTS |
| WHR (warehouse receipts) | Shipment Control (21,493 rows) | NO | Crear tabla WAREHOUSE_RECEIPTS |
| Consignatarios | Shipment Control (5,465 rows) | NO | Crear tabla CONSIGNEES |
| Incidencias detalladas | Incidencias (1,098 + reclamos + penalidades) | NO | Crear tabla INCIDENTS |
| Inventario semanal | Inventario (43 sheets de snapshots) | Parcial (tabla ERP-Inventario) | Expandir |
| Canal Rojo (aduana) | Liquidación (998 rows) | NO | Crear tabla CUSTOMS_HOLDS |
| Reviews post-entrega | Envios (20,148 rows) | NO | Crear tabla REVIEWS |
| Pagos viajeros | Pagos viajeros (1,978 rows) | NO | Crear tabla TRAVELER_PAYMENTS |
| Solicitudes stock | Compras Stock (831 rows) | Parcial (tabla Requerimiento) | Expandir |
| Compras locales/recompra | Compras locales (34 rows) | NO | Agregar a PURCHASES con tipo "Local" |
| Requerimientos oficina | Requerimientos (1,906 rows) | NO | Separar o unificar con ORDERS |
| Comisiones MKP | Pricing (655 rows) | NO | Crear tabla MKP_COMMISSIONS |
| KPIs de operación | Status Intl (TimeStamp), Code Library (KPI) | NO | Crear tabla KPI_METRICS o calcular |

### 10.2 Modelo de Base de Datos Completo (18 tablas core)

```
═══ CORE (8 tablas — del análisis anterior) ═══
  CLIENTS, ORDERS, ORDER_ITEMS, PURCHASES, TRACKINGS,
  SHIPMENTS, DISPATCHES, DISPATCH_ITEMS

═══ FINANCIERO (4 tablas) ═══
  PAYMENTS              ← Avance Ventas (Métodos Pago)
  COURIER_SETTLEMENTS   ← Liquidación Couriers (Alexim, etc.)
  CUSTOMS_HOLDS         ← Liquidación (Canal Rojo + Pagos Impuestos)
  TRAVELER_PAYMENTS     ← Pagos viajeros

═══ PRODUCTO (3 tablas) ═══
  SKU_MASTER            ← Code Library (H.Stock + H.Internacional)
  CATEGORIES            ← Categorías finales 2026
  PRICING_RULES         ← Pricing Intl (multicanal)

═══ OPERACIONES (3 tablas) ═══
  WAREHOUSE_RECEIPTS    ← Shipment Control (WHR)
  CONSIGNEES            ← Shipment Control (Consignatarios)
  INCIDENTS             ← Incidencias Grupo Unaluka

═══ INVENTARIO (2 tablas) ═══
  INVENTORY_COUNTS      ← Inventario Grupo (conteos semanales)
  INVENTORY_SHRINKAGE   ← Inventario (Merma)

═══ COMERCIAL (2 tablas) ═══
  SALES_TARGETS         ← Metas 2025 (vendedor×marca×canal)
  MKP_COMMISSIONS       ← Pricing (comisiones por marketplace)

═══ SOPORTE (2 tablas) ═══
  STOCK_REQUESTS        ← Compras Stock (Solicitud)
  REVIEWS               ← Envios (Reviews Summary)

═══ INTERNOS (2 tablas — opcionales) ═══
  OFFICE_REQUESTS       ← Requerimientos Oficina (OF orders)
  INTERNAL_PURCHASES    ← Compras Internas (PI orders)

═══ SISTEMA (2 tablas) ═══
  AUDIT_LOG             ← Status Intl (TimeStamp) — nuevo
  CHANNEL_REFERENCE     ← Avance Ventas (Canales de venta, 60 códigos)
```

### 10.3 Relación Completa

```
CLIENTS ──< ORDERS ──< ORDER_ITEMS ──< PURCHASES ──< TRACKINGS >── SHIPMENTS
   │            │           │               │             │            │
   │            │           │               │             └── WAREHOUSE_RECEIPTS
   │            │           │               │
   │            │           │               └── TRAVELER_PAYMENTS
   │            │           │
   │            │           ├──< DISPATCH_ITEMS >── DISPATCHES ──< REVIEWS
   │            │           │
   │            │           └──> SKU_MASTER ──> CATEGORIES
   │            │                    │
   │            │                    └──> PRICING_RULES ──> MKP_COMMISSIONS
   │            │
   │            ├──< PAYMENTS
   │            ├──< INCIDENTS
   │            └──> CONSIGNEES (via DNI)
   │
   └──< ADDRESSES

COURIER_SETTLEMENTS ──< SHIPMENTS (via transport_document)
CUSTOMS_HOLDS ──< SHIPMENTS (via guía)
STOCK_REQUESTS ──< PURCHASES (via AR code → item)
INVENTORY_COUNTS ──> SKU_MASTER (via SKU)
SALES_TARGETS ──> CHANNEL_REFERENCE
```

---

## 11. RECOMENDACIONES INMEDIATAS

### Lo que hay que hacer PRIMERO

1. **Crear tabla SKU_MASTER** — unificar Code Library H.Stock + H.Internacional + Status Stock BD Stock. Es la base de todo pricing, inventario y operación.

2. **Crear tabla WAREHOUSE_RECEIPTS** — los 21,493 WHRs de Shipment Control son el link entre tracking USA y embarque Perú. Sin esto no hay trazabilidad.

3. **Crear tabla INCIDENTS** — las incidencias están en 1 Excel con 12 hojas. Sin DB, no hay KPIs de operación ni accountability.

4. **Crear tabla COURIER_SETTLEMENTS** — la liquidación con Alexim (5,425 docs) es 100% manual. Automizar pagos y conciliación.

5. **Migrar PRICING_RULES** — el pricing multicanal (49 columnas × 6 canales) debería ser calculado por el backend, no mantenido en Excel.

### Lo que se puede ELIMINAR inmediatamente

- 43 hojas de snapshots de inventario → 1 tabla con fecha de conteo
- 15+ hojas "Tabla dinámica" → queries en el frontend
- Hojas IMPORTRANGE vacías → links directos en DB
- Hojas Hoja37/110/112 sin nombre → basura
- Sheets duplicados entre archivos (Embarque2025 aparece en 3 archivos)

### Orden de migración sugerido

```
Semana 1-2: SKU_MASTER + CATEGORIES + PRICING_RULES
Semana 2-3: WAREHOUSE_RECEIPTS + CONSIGNEES
Semana 3-4: COURIER_SETTLEMENTS + CUSTOMS_HOLDS + TRAVELER_PAYMENTS
Semana 4-5: INCIDENTS + REVIEWS
Semana 5-6: INVENTORY + STOCK_REQUESTS + SALES_TARGETS
Semana 6-7: INTERNAL (OFFICE_REQUESTS, INTERNAL_PURCHASES)
```

---

*Análisis generado el 2026-03-21 con 6 agentes paralelos procesando 25 archivos Excel (212 MB, 342 hojas).*
*Integrado con análisis previo de NocoDB (39 tablas, 113K+ registros).*
