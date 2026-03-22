# PROPUESTA DE REESTRUCTURACION — Unaluka Flow (NocoDB)

**Fecha:** 2026-03-21
**Contexto:** Migración de modelo monolítico (181 campos en 1 tabla) a modelo relacional normalizado (8 tablas)
**Objetivo:** Usar NocoDB como backend MySQL con frontend custom en apps-unaluka

---

## 1. SITUACION ACTUAL vs OBJETIVO

### Hoy (Monolito)

```
ERP - Items Status (31,000 × 181 campos = 5.6M celdas)
├── Datos de VENTA ──────── ~35 campos
├── Datos de COMPRA ─────── ~25 campos (prefijo 📌)
├── Datos de SEGUIMIENTO ── ~10 campos
├── Datos de EMBARQUE ───── ~10 campos
├── Datos de ALMACEN ────── ~5 campos
├── Datos de ESTADO ─────── ~15 campos (duplicados entre tablas)
├── Fórmulas/Cálculos ───── ~30 campos
├── Residuos de Sheets ──── ~5 campos
├── Campos de prueba ────── ~3 campos
└── Duplicados de Órdenes ─ ~15 campos

+ Órdenes (24,920 × 87 campos) con post-venta + despacho incrustados
+ Item Seguimiento (30,833) — copia 1:1 de Items Status
+ 4 tablas bien diseñadas ABANDONADAS (Compra=167, Despacho=88, PostVenta=86, Embarque=106)
```

### Objetivo (8 Tablas Normalizadas)

```
CLIENTS ──< ORDERS ──< ORDER_ITEMS ──< PURCHASES ──< TRACKINGS >── SHIPMENTS
                │
                ├──< DISPATCHES ──< DISPATCH_ITEMS ──> ORDER_ITEMS
                │
                └──< PAYMENTS
```

---

## 2. MODELO ENTIDAD-RELACION

```
                    ┌──────────────┐
                    │   CLIENTS    │
                    │  (19,512)    │
                    └──────┬───────┘
                           │ 1:N
                    ┌──────┴───────┐
                    │  ADDRESSES   │
                    │   (7,059)    │
                    └──────┬───────┘
                           │
              ┌────────────┼────────────────┐
              │            │                │
       ┌──────┴───────┐   │         ┌──────┴───────┐
       │   ORDERS     │   │         │   PAYMENTS   │
       │  (~25,000)   │   │         │              │
       └──────┬───────┘   │         └──────────────┘
              │ 1:N       │
       ┌──────┴───────┐   │
       │ ORDER_ITEMS  │   │
       │  (~31,000)   │   │
       └──────┬───────┘   │
              │ 1:N       │
       ┌──────┴───────┐   │
       │  PURCHASES   │   │
       │  (~35,000)   │   │
       └──────┬───────┘   │
              │ 1:N       │
       ┌──────┴───────┐   │
       │  TRACKINGS   │   │
       │  (~50,000)   │   │
       └──────┬───────┘   │
              │ N:1       │
       ┌──────┴───────┐   │
       │  SHIPMENTS   │   │
       │   (valijas)  │   │
       └──────────────┘   │
                          │
       ┌──────────────┐   │
       │  DISPATCHES  │───┘
       │  (~25,000)   │
       └──────┬───────┘
              │ 1:N
       ┌──────┴───────┐
       │DISPATCH_ITEMS│
       └──────────────┘
```

### Cardinalidades

| Relación | Tipo | Ejemplo |
|----------|------|---------|
| Client → Orders | 1:N | Un cliente tiene muchos pedidos |
| Order → Order Items | 1:N | Un pedido tiene N líneas de producto |
| Order Item → Purchases | 1:N | 10 iPads → factura de 5 + factura de 3 + factura de 2 |
| Purchase → Trackings | 1:N | 1 factura genera N trackings de envío |
| Shipment → Trackings | 1:N | 1 valija contiene N trackings |
| Order → Dispatches | 1:N | 1 pedido se envía en N despachos parciales |
| Dispatch → Dispatch Items | 1:N | 1 despacho lleva N ítems con sus cantidades |
| Order → Payments | 1:N | 1 pedido puede tener N pagos (parciales) |

---

## 3. DEFINICION DE TABLAS

### 3.1 ORDERS (Ordenes)

> Cada pedido de un cliente. Unidad principal de negocio.

| Campo | Tipo | Null | Default | Descripción |
|-------|------|------|---------|-------------|
| `id` | PK AUTO | - | - | ID interno |
| `order_number` | Formula | - | `"UP" + (1000000 + id)` | Número visible |
| `client_id` | FK → clients | NO | - | Cliente |
| `address_id` | FK → addresses | YES | - | Dirección de entrega |
| `seller` | SingleSelect | YES | - | UL4, UL5, UL18, UL19, UL20, UL23, UL24, Bot |
| `sales_channel` | Text | YES | - | UL-WEB, UL-WEB-ST, AZ-WEB, etc. |
| `ad_channel` | Text | YES | - | Canal de publicidad |
| `company` | Text | YES | - | Empresa (Unaluka, Aztra, etc.) |
| `business_name` | Text | YES | - | Razón social |
| `total_sale` | Decimal(10,2) | YES | - | Total de venta S/ |
| `shipping_payment` | Decimal(10,2) | YES | 0 | Pago de envío |
| `payment_type` | SingleSelect | YES | - | Parcial, Total |
| `document_type` | SingleSelect | YES | Ticket | Ticket, Ticket/Boleta, Ticket/Factura, Factura |
| `sale_type` | Formula | - | - | Stock si canal tiene "-ST", sino Internacional |
| `order_status` | SingleSelect | NO | Activa | Activa, Cancelada, Completada |
| `vip` | Checkbox | NO | false | |
| `shopify_order` | Text | YES | - | ID de Shopify |
| `quotation` | Text | YES | - | Código de cotización |
| `sales_comment` | Text | YES | - | Comentario de ventas |
| `created_at` | DateTime | NO | NOW() | Fecha de creación |
| `completed_at` | DateTime | YES | - | Fecha de finalización |

**Campos ELIMINADOS vs Órdenes actual** (se resuelven con JOINs desde el frontend):
- ~~Items Productos, Items SKUs, Items Cantidad, Items Código de Compra, Items Venta, Items Códigos de barra~~ → JOIN a order_items
- ~~Cliente nombres, apellidos, teléfono, correo, documento, nombre completo, tipo de documento~~ → JOIN a clients
- ~~DIR Dirección, Provincia, Departamento, Distrito~~ → JOIN a addresses
- ~~Estados Generales Pedido~~ → CALCULADO del peor estado de order_items
- ~~Todos los campos de Post-Venta~~ → tabla Post Venta separada (ya existe)
- ~~Todos los campos de Despacho~~ → tabla Dispatches separada

**Campos conservados de Órdenes actual:** Order ID, Total, Fecha creación, Canal de Venta, Canal Publicidad, Razón Social, Cotización, VIP, Shopify Pedido, Tipo de Documento, Pago, Vendedor, Empresa.

---

### 3.2 ORDER_ITEMS (Items del Pedido)

> Cada línea de producto dentro de un pedido. iPad×5 = 1 item con qty=5.

| Campo | Tipo | Null | Default | Descripción |
|-------|------|------|---------|-------------|
| `id` | PK AUTO | - | - | |
| `order_id` | FK → orders | NO | - | Pedido padre |
| `item_code` | Text | YES | - | Order Line ID original |
| `reference_code` | Text | YES | - | Código de compra |
| `product_name` | Text | NO | - | Nombre del producto |
| `description` | LongText | YES | - | Descripción |
| `sku` | Text | YES | - | SKU interno |
| `sku_mkp` | Text | YES | - | SKU del marketplace |
| `quantity` | Int | NO | 1 | Cantidad solicitada |
| `unit_price_quoted_usd` | Decimal(10,2) | YES | - | Costo unitario cotizado $ |
| `total_quoted_usd` | Formula | - | - | unit_price × quantity |
| `sale_price_pen` | Decimal(10,2) | YES | - | Venta S/ |
| `sale_unit_price_pen` | Decimal(10,2) | YES | - | Venta unitaria S/ |
| `exchange_rate` | Decimal(5,2) | YES | - | Tipo de cambio |
| `total_quoted_pen` | Formula | - | - | total_quoted_usd × exchange_rate |
| `link_product` | URL | YES | - | Link de cotización |
| `purchase_type` | SingleSelect | YES | - | Local, Internacional, Stock |
| `transport_type` | SingleSelect | YES | - | Courier, Viajero |
| `division` | SingleSelect | YES | - | Beauty, Tech, Lifestyle and Living |
| `category` | Text | YES | - | Categoría principal |
| `category_2` | Text | YES | - | Subcategoría 2 |
| `category_3` | Text | YES | - | Subcategoría 3 |
| `category_4` | Text | YES | - | Subcategoría 4 |
| `brand` | SingleSelect | YES | - | Marca |
| `condition` | SingleSelect | YES | NUEVO | NUEVO, USADO, REFURBISH |
| `barcode` | Text | YES | - | Código de barras REAL (validado) |
| `product_allowed` | SingleSelect | YES | - | Restringido, No Restringido |
| `status` | SingleSelect | NO | Pendiente Compra | Estado maestro del ítem (ver sección 5) |
| `cancelled` | Checkbox | NO | false | |
| `cancellation_reason` | SingleSelect | YES | - | Motivo de cancelación |
| `vip` | Checkbox | NO | false | |
| `priority_purchase` | Checkbox | NO | false | Compra priorizada |
| `customer_deadline` | Date | YES | - | Fecha límite cliente |
| `promised_days` | Int | YES | - | Días hábiles prometidos |
| `days_remaining` | Formula | - | - | DATETIME_DIFF(deadline, NOW(), "d") |
| `created_at` | DateTime | NO | NOW() | |

**Origen de los datos:** Columnas de VENTA de Items Status actual (sin los campos 📌 de compra, sin los de seguimiento/embarque/almacén).

---

### 3.3 PURCHASES (Compras)

> Cada compra/factura realizada. Un ítem de 30 unidades con 3 facturas = 3 registros.

| Campo | Tipo | Null | Default | Descripción |
|-------|------|------|---------|-------------|
| `id` | PK AUTO | - | - | |
| `item_id` | FK → order_items | NO | - | Ítem que se está comprando |
| `invoice_number` | Text | YES | - | Número de factura |
| `purchase_link` | URL | YES | - | Link de compra |
| `store` | SingleSelect | YES | - | Amazon, Falabella, eBay, B&H, Dyson, etc. |
| `email_account` | SingleSelect | YES | - | Email usado |
| `credit_card` | SingleSelect | YES | - | Últimos 4 dígitos de tarjeta |
| `country` | Text | YES | USA | País de compra |
| `buyer` | SingleSelect | YES | - | UL12, UL9, UL4, UL3, Apoyo, ULC |
| `quantity_purchased` | Int | NO | - | Cantidad en esta factura |
| `unit_cost_usd` | Currency | YES | - | Costo unitario $ |
| `taxes_usd` | Decimal(10,2) | YES | 0 | Impuestos $ |
| `shipping_usd` | Decimal(10,2) | YES | 0 | Envío $ |
| `extra_costs_usd` | Decimal(10,2) | YES | 0 | Costos extra $ |
| `discount_usd` | Decimal(10,2) | YES | 0 | Descuento $ |
| `total_cost_usd` | Formula | - | - | SUM(unit_cost×qty, taxes, shipping, extras) - discount |
| `exchange_rate` | Decimal(5,2) | YES | - | |
| `total_cost_pen` | Formula | - | - | total_cost_usd × exchange_rate |
| `purchase_status` | SingleSelect | NO | Pendiente Compra | Ver estados abajo |
| `reception_type` | SingleSelect | YES | Courier Extranjero | Courier Extranjero, Viajero |
| `on_hold` | Checkbox | NO | false | |
| `on_hold_reason` | SingleSelect | YES | - | Validación Tardía, Cotización Desfazada, etc. |
| `on_hold_duration_hr` | Decimal(5,2) | YES | - | |
| `overcost_amount` | Currency | YES | - | Monto sobrecosto |
| `overcost_reason` | SingleSelect | YES | - | |
| `message_to_sales` | LongText | YES | - | |
| `incident_type` | SingleSelect | YES | - | |
| `incident_followup` | SingleSelect | YES | - | Pendiente, Proveedor Contactado, Reembolso, etc. |
| `guide` | Text | YES | - | Guía |
| `purchased_at` | Date | YES | - | Fecha de compra |
| `confirmed_at` | Date | YES | - | Fecha compra confirmada |
| `warehouse_foreign_at` | Date | YES | - | Fecha almacén extranjero |
| `repurchase_at` | Date | YES | - | Fecha recompra |
| `purchase_deadline` | Formula | - | - | created_at + 2 days |
| `purchase_delay` | Formula | - | - | Semáforo 🔴🟡🟢 basado en deadline |
| `cancelled` | Checkbox | NO | false | |
| `created_at` | DateTime | NO | NOW() | |

**Estados de `purchase_status`:**
```
Pendiente Compra → Comprado → Pendiente de Recompra → Recomprado → Compra Validada → Almacén Extranjero
```

**Origen de los datos:** Campos con prefijo 📌 de Items Status actual + tabla Compra existente (167 registros).

**Regla de integridad:**
```
SUM(quantity_purchased) WHERE item_id = X  <=  order_items[X].quantity
```

---

### 3.4 TRACKINGS (Seguimiento)

> Cada código de tracking. Una factura puede generar N trackings.

| Campo | Tipo | Null | Default | Descripción |
|-------|------|------|---------|-------------|
| `id` | PK AUTO | - | - | |
| `tracking_code` | Formula | - | `"IMP" + (1000000 + id)` | Código seguimiento interno |
| `purchase_id` | FK → purchases | NO | - | Compra asociada |
| `shipment_id` | FK → shipments | YES | - | Valija (se asigna al embarcar) |
| `tracking_number` | Text | YES | - | Tracking del proveedor |
| `tracking_invoice` | Text | YES | - | Tracking - Invoice |
| `carrier` | Text | YES | - | Transportista |
| `tracking_status` | SingleSelect | NO | Pendiente | Ver estados abajo |
| `warehouse_code` | Text | YES | - | WH code |
| `barcode_received` | Text | YES | - | Código de barras al recepcionar |
| `quantity` | Int | YES | - | Cantidad en este tracking |
| `product_breakdown` | Text | YES | - | Producto desglosado |
| `embarque_group` | Int | YES | - | Grupo embarque |
| `embarque_quantity` | Int | YES | - | Cantidad embarque |
| `embarque_cost` | Decimal(10,2) | YES | - | Costo embarque |
| `alexim_tracking` | Text | YES | - | Tracking cruce Alexim |
| `alexim_register_date` | Date | YES | - | |
| `traveler` | Text | YES | - | Nombre del viajero |
| `scheduled_trip_date` | Date | YES | - | |
| `traveler_logistics_cost` | Decimal(10,2) | YES | - | |
| `coincidence_usa` | Checkbox | NO | false | Coincidencia en USA |
| `incident_type` | SingleSelect | YES | - | Producto Erróneo, Perdida/Robo, Estafa, etc. |
| `incident_status` | SingleSelect | YES | - | Pendiente, Proveedor Contactado, Reembolso, etc. |
| `incident_start_date` | DateTime | YES | - | |
| `warehouse_national_status` | SingleSelect | YES | - | Por Recepcionar, Recepcionado, Revisión, Pendiente Odoo, Subido a Odoo |
| `subtotal_usd` | Decimal(10,2) | YES | - | |
| `taxes_usd` | Decimal(10,2) | YES | - | |
| `shipping_usd` | Decimal(10,2) | YES | - | |
| `extra_costs_usd` | Decimal(10,2) | YES | - | |
| `discount_usd` | Decimal(10,2) | YES | - | |
| `total_usd` | Decimal(10,2) | YES | - | |
| `total_pen` | Decimal(10,2) | YES | - | |
| `import_cost_usd` | Decimal(10,2) | YES | - | |
| `additional_lima_pen` | Decimal(10,2) | YES | - | |
| `weight_kg` | Decimal(5,2) | YES | - | |
| `volume` | Text | YES | - | |
| `purchase_date` | Date | YES | - | |
| `estimated_arrival_usa` | Date | YES | - | |
| `warehouse_usa_validated` | Date | YES | - | |
| `shipment_date` | Date | YES | - | |
| `arrival_date` | Date | YES | - | |
| `warehouse_national_date` | Date | YES | - | |
| `customs_red_channel_date` | Date | YES | - | |
| `dispatch_date` | Date | YES | - | |
| `detention_date` | DateTime | YES | - | |
| `odoo_uploaded_date` | DateTime | YES | - | |
| `cancelled` | MultiSelect | NO | Activo | Activo, Cancelado |
| `created_at` | DateTime | NO | NOW() | |

**Estados de `tracking_status`:**
```
Pendiente → Compra Validada → Almacén Extranjero → Pendiente Embarque → En Tránsito → Detenciones → Por Recepcionar → Recepcionado
```

**Origen de los datos:** Campos de seguimiento/embarque/almacén de Items Status + tabla Item Seguimiento (30,833 registros).

---

### 3.5 SHIPMENTS (Embarques / Valijas)

> Agrupación de trackings para envío internacional USA → Perú.

| Campo | Tipo | Null | Default | Descripción |
|-------|------|------|---------|-------------|
| `id` | PK AUTO | - | - | |
| `shipment_code` | Text UNIQUE | NO | - | Código de valija |
| `consolidated_code` | Text | YES | - | Código consolidado |
| `transport_type` | SingleSelect | NO | - | Alexim, Viajero |
| `traveler_name` | Text | YES | - | Nombre del viajero (si aplica) |
| `origin_country` | Text | YES | USA | |
| `departure_date` | Date | YES | - | Fecha de salida |
| `arrival_date` | Date | YES | - | Fecha de llegada |
| `shipment_status` | SingleSelect | NO | Preparando | Preparando, Embarcado, En Tránsito, En Aduana, Canal Rojo, Recibido |
| `total_weight` | Decimal(8,2) | YES | - | |
| `total_cost` | Decimal(10,2) | YES | - | |
| `created_at` | DateTime | NO | NOW() | |

**Origen:** Tabla Embarque existente (106 registros) + datos de embarque de Items Status.

---

### 3.6 DISPATCHES (Despachos — Última Milla)

> Cada envío parcial al cliente. Una orden puede tener N despachos.

| Campo | Tipo | Null | Default | Descripción |
|-------|------|------|---------|-------------|
| `id` | PK AUTO | - | - | |
| `dispatch_code` | Text UNIQUE | YES | - | COD_ENVIO |
| `order_id` | FK → orders | NO | - | Pedido |
| `address_id` | FK → addresses | YES | - | Dirección de entrega |
| `dispatch_status` | SingleSelect | NO | Listo para entrega | Ver estados abajo |
| `courier` | SingleSelect | YES | - | Olva, Logis Pro, Uber Flash, Siman Xpress, Recojo |
| `courier_tracking` | Text | YES | - | Tracking del courier nacional |
| `courier_ticket` | Text | YES | - | |
| `courier_comment` | Text | YES | - | |
| `shipping_value` | Decimal(10,2) | YES | - | Valor del envío |
| `weight` | Int | YES | 1 | Peso en kg |
| `maps_link` | URL | YES | - | |
| `delivery_type` | MultiSelect | YES | - | Domicilio, Recojo Unaluka, Contra Entrega, Agencia |
| `packaging_type` | MultiSelect | YES | Paquete | Paquete, Sobre |
| `label_generated` | Checkbox | NO | false | |
| `label_attachment` | Attachment | YES | - | |
| `photo_before_send` | Attachment | YES | - | |
| `photo_delivery` | Attachment | YES | - | |
| `incident_type` | SingleSelect | YES | - | Robo, Pérdida, Reagendado, Sin Stock |
| `olva_cost` | Decimal(10,2) | YES | - | |
| `olva_invoice` | Text | YES | - | |
| `culmination_validated` | Checkbox | NO | false | |
| `receiving_person` | Text | YES | - | Quién recibe |
| `picking_date` | DateTime | YES | - | |
| `in_route_date` | DateTime | YES | - | |
| `completed_date` | DateTime | YES | - | |
| `customer_delivery_date` | Date | YES | - | |
| `delivery_deadline` | Date | YES | - | |
| `incident_date` | DateTime | YES | - | |
| `inverse_logistics_date` | DateTime | YES | - | |
| `created_at` | DateTime | NO | NOW() | |

**Estados de `dispatch_status`:**
```
Listo para Entrega → Picking y Packing → En Ruta → Completado
                                            ↓
                                    Incidencias de Envío → Logística Inversa
                                                        → Pendiente de Recojo Oficina
```

**Origen:** Tabla Despacho existente (88 registros) + campos de despacho incrustados en Órdenes.

---

### 3.7 DISPATCH_ITEMS (Items por Despacho)

> Qué items y en qué cantidad van en cada despacho parcial.

| Campo | Tipo | Null | Default | Descripción |
|-------|------|------|---------|-------------|
| `id` | PK AUTO | - | - | |
| `dispatch_id` | FK → dispatches | NO | - | Despacho |
| `item_id` | FK → order_items | NO | - | Ítem del pedido |
| `quantity_dispatched` | Int | NO | - | Cantidad despachada en este envío |

**Regla de integridad:**
```
SUM(quantity_dispatched) WHERE item_id = X  <=  order_items[X].quantity
```

**Esta tabla NO existe hoy.** Es nueva y resuelve el problema de envíos parciales que Katy identificó: *"pierden la visibilidad cuando dicen ok ya despaché esta UP, pero no ven qué tanto de esa UP han despachado"*.

---

### 3.8 PAYMENTS (Pagos) — Expandir la existente

> Cada pago recibido del cliente.

| Campo | Tipo | Null | Default | Descripción |
|-------|------|------|---------|-------------|
| `id` | PK AUTO | - | - | |
| `order_id` | FK → orders | NO | - | Pedido |
| `payment_date` | DateTime | NO | NOW() | |
| `amount` | Decimal(10,2) | NO | - | Monto |
| `currency` | SingleSelect | YES | PEN | PEN, USD |
| `method` | Text | YES | - | Yape, Transferencia, etc. |
| `bank` | Text | YES | - | |
| `operation_code` | Text | YES | - | |
| `payment_type` | SingleSelect | YES | Pago Regular | Regular, En 2 partes |
| `status` | SingleSelect | NO | Pendiente | Pendiente, Validado, Rechazado |
| `exchange_rate` | Decimal(5,2) | YES | - | |
| `deposit` | Text | YES | - | Monto abono |
| `receipt_attachment` | Attachment | YES | - | Comprobante |
| `client_receipt` | Attachment | YES | - | Abono cliente |

**Origen:** Tabla ERP - Pagos existente (397 registros). Se mantiene, solo se amplía para cubrir todos los pedidos.

---

### 3.9 Tablas que SE MANTIENEN sin cambios

| Tabla | Registros | Cambios |
|-------|-----------|---------|
| **ERP - Clientes** | 19,512 | Ninguno — bien diseñada |
| **ERP - Direcciones** | 7,059 | Ninguno — bien diseñada |
| **Feriados** | — | Ninguno — tabla de referencia |
| **Empresas** | — | Ninguno — tabla maestra |
| **Canal de Ventas** | — | Ninguno — tabla maestra |
| **Categorías** | — | Ninguno — tabla maestra |
| **Viajes programados** | — | Ninguno — tabla de referencia |
| **Tarifario Viajeros** | — | Ninguno — tabla de referencia |

---

## 4. MAPEO DE MIGRACION DE CAMPOS

### De Items Status (181 campos) → Nuevas tablas

| Campos Actuales en Items Status | Va a → | Tabla Destino |
|--------------------------------|--------|---------------|
| Order ID, Producto, Cantidad, SKU, Venta S/, Vendedor, Canal, Tipo de Venta, Tipo de Compra, Categorías, Divisiones, Marca, VIP, Cancelado, Días Límite, Condición, Link Producto, Descripción, Código de Barras, Precio Lista | → | **ORDER_ITEMS** |
| 📌Comprador, 📌Costo, 📌Taxes, 📌Shipping, 📌Costos Extra, 📌Descuento, 📌Factura, 📌Link Compra, 📌Email, 📌Tarjeta, 📌Tienda, 📌País, 📌Monto Sobrecosto, 📌Motivo On Hold, On Hold, Tracking Compra, Recepción, Guía, Código de Compra, Compra Priorizada, Compra Cancelada, Mensaje a Ventas | → | **PURCHASES** |
| WH, Reference code, Tracking, Tracking Cruce Alexim, Código de Barras, Estado de Embarque, Estado Almacén Nacional, ITEM Alexim, TRACKING_NUMBER, Grupo Embarque, Cantidad Embarque, Costo Embarque, Kg, Vol, Viajero, Costo Viajero, Consignatario, DNI Consignatario, Cod Consolidado, Traducción, MODELO_ARTICULO, TRADUCCION_ARTICULO | → | **TRACKINGS** |
| Estado General del Pedido, Estado Compra, Estado Pedido, Seguimiento | → | **Calculados** (no se copian — se derivan de purchases/trackings) |
| Sheet Status *, prueba, Temporal, Analisis, Filtro Recepción/Creación, Factura Modificada, Detalle Formula | → | **ELIMINADOS** |

### De Órdenes (87 campos) → Limpieza

| Campos Actuales en Órdenes | Acción |
|----------------------------|--------|
| Items Productos, Items SKUs, Items Cantidad, Items Código Compra, Items Venta, Items Códigos de barra | **ELIMINAR** — JOIN a order_items |
| Cliente apellidos/nombres/teléfono/correo/documento/completo/tipo doc | **ELIMINAR** — JOIN a clients |
| DIR Dirección/Provincia/Departamento/Distrito | **ELIMINAR** — JOIN a addresses |
| Estados Generales Pedido | **ELIMINAR** — Calculado del peor estado de items |
| Estado Post Venta, Fecha Listo Entrega, Motivo Observación, Pago PV, Acciones Desplegadas, Coordenadas PV, Referencia PV, Fecha Coordinación PV, Fecha Despacho PV | **MOVER** → Post Venta (ya existe, expandir) |
| Estado Despacho, Courier Nacional, Tracking Despacho, COD_ENVÍO, Peso, Valor Envío, Fotos, Etiqueta, Fechas despacho | **MOVER** → Dispatches |
| Estado Facturación, Nro Documento Factura, Comprobante Ticket | **MOVER** → tabla Facturación (ya existe) |

---

## 5. LOGICA DE ESTADOS

### 5.1 Estado Maestro del Item (`order_items.status`)

```
Para INTERNACIONAL:

  PENDING_PURCHASE ──→ PURCHASED ──→ PURCHASE_CONFIRMED ──→ WAREHOUSE_FOREIGN
         │                  │                                       │
         │                  ↓                                       │
         │         PENDING_REPURCHASE ──→ REPURCHASED ──┘           │
         │                                                          ↓
         │                                              IN_TRANSIT ──→ IN_CUSTOMS
         │                                                                │
         │                                                                ↓
         └──────────────────────────────────────────────────→ WAREHOUSE_NATIONAL
                                                                          │
                                                                          ↓
                                                              PENDING_DISPATCH
                                                                          │
                                                                          ↓
                                                           PARTIALLY_DISPATCHED
                                                                          │
                                                                          ↓
                                                                    DISPATCHED
                                                                          │
                                                                          ↓
                                                                    DELIVERED


Para STOCK:

  WAREHOUSE_NATIONAL ──→ PENDING_DISPATCH ──→ DISPATCHED ──→ DELIVERED
```

### 5.2 Estado de la Orden (CALCULADO — nunca se escribe manualmente)

```python
def calcular_estado_orden(order):
    items = order.items.filter(cancelled=False)

    if all(i.status == 'DELIVERED' for i in items):
        return 'COMPLETADA'
    if all(i.status == 'CANCELLED' for i in items):
        return 'CANCELADA'

    # Retornar el estado más atrasado
    priority = [
        'PENDING_PURCHASE', 'PURCHASED', 'PURCHASE_CONFIRMED',
        'PENDING_REPURCHASE', 'REPURCHASED', 'WAREHOUSE_FOREIGN',
        'IN_TRANSIT', 'IN_CUSTOMS', 'WAREHOUSE_NATIONAL',
        'PENDING_DISPATCH', 'PARTIALLY_DISPATCHED', 'DISPATCHED', 'DELIVERED'
    ]
    worst = max(priority.index(i.status) for i in items if i.status != 'CANCELLED')
    return priority[min(priority.index(i.status) for i in items if i.status != 'CANCELLED')]
```

### 5.3 Eventos que Disparan Cambio de Estado

| Evento | Tabla afectada | Campo | Nuevo estado del ITEM |
|--------|----------------|-------|----------------------|
| Se crea purchase con factura | purchases | purchase_status = Comprado | → PURCHASED |
| Cielo valida la compra | purchases | purchase_status = Compra Validada | → PURCHASE_CONFIRMED |
| Llega tracking a WH USA | trackings | tracking_status = Almacén Extranjero | → WAREHOUSE_FOREIGN |
| Se asigna a valija | trackings | shipment_id set | (sin cambio de item status) |
| Valija embarca | shipments | status = En Tránsito | → IN_TRANSIT |
| Almacén escanea barcode REAL | trackings | barcode_received set + status = Recepcionado | → WAREHOUSE_NATIONAL |
| Se crea dispatch con este item | dispatch_items | created | → PENDING_DISPATCH |
| Dispatch en ruta | dispatches | status = En Ruta | → PARTIALLY_DISPATCHED (o DISPATCHED si es el último) |
| Dispatch completado | dispatches | status = Completado | → DELIVERED (si toda la qty fue despachada) |

### 5.4 Validaciones que PREVIENEN Estados Falsos

```
REGLA 1: No marcar WAREHOUSE_NATIONAL si:
  - barcode_received = SKU del producto
  - barcode_received = ASIN del producto (empieza con B0)
  - barcode_received = "false"
  - barcode_received está vacío
  - No existe al menos 1 tracking con tracking_number no vacío

REGLA 2: No marcar PURCHASED si:
  - No hay purchase con invoice_number no vacío

REGLA 3: No marcar DISPATCHED si:
  - SUM(quantity_dispatched) < order_item.quantity
  → En ese caso es PARTIALLY_DISPATCHED

REGLA 4: No marcar orden como COMPLETADA si:
  - Algún item activo no está en DELIVERED
```

---

## 6. ARQUITECTURA FRONTEND

### 6.1 Stack

```
Frontend:  apps-unaluka (React 18 + TS + Vite + Chakra UI) — Puerto 5173
Backend:   apis-unalukaglobal (NestJS 10 + TypeORM) — Puerto 30003
Database:  MySQL 8 (tablas de NocoDB) — Puerto 3306
Automaciones: N8N (webhooks de NocoDB)
```

### 6.2 Enfoque: NocoDB como MySQL Backend

```
┌───────────────────────┐
│   Frontend (React)     │  Renderiza vistas por rol
│   apps-unaluka         │  Filtros, búsqueda, acciones
└───────────┬───────────┘
            │ HTTP REST
            ▼
┌───────────────────────┐
│   Backend (NestJS)     │  SQL JOINs eficientes
│   apis-unalukaglobal   │  Lógica de negocio
│                        │  Validaciones
│   NocoDB Module        │  Calcula estados
└───────────┬───────────┘
            │ SQL directo (TypeORM / raw queries)
            ▼
┌───────────────────────┐
│   MySQL 8 (NocoDB)     │  Tablas normalizadas
│   Base: Unaluka Flow   │  Índices optimizados
└───────────┬───────────┘
            │ Webhooks
            ▼
┌───────────────────────┐
│   N8N                  │  Notificaciones
│   Automaciones         │  Integraciones externas
└───────────────────────┘
```

### 6.3 Query Principal (Vista unificada — reemplaza Items Status de 181 campos)

```sql
SELECT
  o.id AS order_id,
  CONCAT('UP', 1000000 + o.id) AS order_number,
  o.seller,
  o.sales_channel,
  o.company,
  o.order_status,
  o.vip,

  oi.id AS item_id,
  oi.product_name,
  oi.sku,
  oi.quantity,
  oi.sale_price_pen,
  oi.status AS item_status,
  oi.division,
  oi.purchase_type,
  oi.brand,
  oi.customer_deadline,

  p.id AS purchase_id,
  p.invoice_number,
  p.purchase_status,
  p.buyer,
  p.store,
  p.total_cost_usd,
  p.purchased_at,

  t.id AS tracking_id,
  t.tracking_number,
  t.tracking_status,
  t.warehouse_code,
  t.barcode_received,
  t.warehouse_national_status,

  sh.shipment_code,
  sh.shipment_status,

  d.dispatch_code,
  d.dispatch_status,
  d.courier,
  d.courier_tracking,

  c.nombre_completo AS client_name,
  c.telefono AS client_phone,
  c.correo AS client_email,

  addr.direccion AS delivery_address,
  addr.distrito,
  addr.provincia,
  addr.departamento

FROM order_items oi
  JOIN orders o ON oi.order_id = o.id
  LEFT JOIN purchases p ON p.item_id = oi.id
  LEFT JOIN trackings t ON t.purchase_id = p.id
  LEFT JOIN shipments sh ON t.shipment_id = sh.id
  LEFT JOIN dispatch_items di ON di.item_id = oi.id
  LEFT JOIN dispatches d ON di.dispatch_id = d.id
  JOIN clients c ON o.client_id = c.id
  LEFT JOIN addresses addr ON o.address_id = addr.id
WHERE oi.cancelled = false
ORDER BY o.created_at DESC;
```

### 6.4 Módulos del Frontend

| Módulo | Usuario | Lee de | Escribe en |
|--------|---------|--------|------------|
| **Dashboard** | Gerencia | Vista SQL (todas las tablas) | Nada |
| **Ventas** | Vendedores (UL4-UL24) | orders + order_items | orders, order_items |
| **Compras** | Andrea, compradores | order_items + purchases | purchases |
| **Seguimiento** | Cielo | purchases + trackings | trackings |
| **Embarque** | Embarque | trackings + shipments | shipments, trackings.shipment_id |
| **Almacen** | Almacén | trackings (barcode) | trackings.barcode_received + status |
| **Post-Venta** | Adrián, coordinación | orders (post-venta) | orders (campos PV) |
| **Despacho** | Melanie, Jean | dispatches + dispatch_items | dispatches, dispatch_items |

---

## 7. PLAN DE EJECUCION

### Fase 0: Emergencia (Hoy)
```
□ Revertir 52 items fantasma a "Pendiente Compra" (SQL UPDATE)
□ Limpiar barcodes = SKU / ASIN / "false" (SQL UPDATE)
□ Fix webhook N8N: "Tracking" → "Tracking Compra"
□ Backup completo CSV de todas las tablas
```

### Fase 1: Estabilizar Modelo Actual (Semana 1-2)
```
□ Auditar los 21,274 items en "Comprado" — determinar estado real
□ Llenar divisiones por match de SKU (SQL masivo)
□ Conectar Item Seguimiento ↔ Items Status via SQL views
□ Documentar diagrama ER del estado actual
```

### Fase 2: Crear Modelo Nuevo en UAT (Semana 2-3)
```
□ Crear las 8 tablas en NocoDB UAT
□ Escribir scripts de migración: Items Status → order_items + purchases + trackings
□ Migrar datos de Compra (167) + Despacho (88) + Embarque (106)
□ Validar conteos: registros origen = registros destino
□ Crear índices en MySQL para los JOINs del frontend
```

### Fase 3: Frontend Modules (Semana 3-6)
```
□ Módulo Despacho con envíos parciales (dispatch_items)
□ Módulo Post-Venta con coordinación
□ Módulo Compras con purchases separadas
□ Módulo Seguimiento con trackings 1:N
□ Dashboard con estados calculados
□ Testing con operación en UAT
```

### Fase 4: Migración Producción (Semana 6-7)
```
□ Freeze operación (fin de semana, ~4 horas)
□ Ejecutar migración con scripts probados
□ Validar integridad
□ Switch frontend a nuevo modelo
□ Mantener tablas viejas read-only 2 semanas (rollback)
□ Desactivar tablas viejas tras validación
```

---

## 8. RESUMEN DE CAMBIOS

### Lo que se CREA nuevo

| Tabla | Propósito |
|-------|-----------|
| `ORDER_ITEMS` | Reemplaza la parte de VENTA de Items Status |
| `PURCHASES` | Reemplaza campos 📌 de Items Status + tabla Compra |
| `TRACKINGS` | Reemplaza Item Seguimiento (ahora 1:N real con purchases) |
| `SHIPMENTS` | Reemplaza/expande tabla Embarque |
| `DISPATCH_ITEMS` | **NUEVA** — resuelve envíos parciales |

### Lo que se MANTIENE

| Tabla | Nota |
|-------|------|
| `CLIENTS (ERP - Clientes)` | Sin cambios |
| `ADDRESSES (ERP - Direcciones)` | Sin cambios |
| `ORDERS (ERP - Ordenes)` | Se limpia: quitar campos denormalizados |
| `PAYMENTS (ERP - Pagos)` | Se expande para cubrir todos los pedidos |
| `DISPATCHES (Despacho)` | Se expande |
| `POST VENTA` | Se expande |
| Tablas maestras | Sin cambios |

### Lo que se ELIMINA

| Elemento | Razón |
|----------|-------|
| `ERP - Items Status` (181 campos) | Reemplazada por ORDER_ITEMS + PURCHASES + TRACKINGS |
| `ERP - Item Seguimiento` (55 campos) | Reemplazada por TRACKINGS |
| 17 campos denormalizados en Órdenes | Resueltos con JOINs |
| 39 vistas de Items Status | Reemplazadas por frontend |
| Campos prueba/temporal/análisis | Basura |
| Campos Sheet Status * | Residuos de migración |
| Bot manual de Ernesto | Reemplazado por estado calculado |

---

*Propuesta generada el 2026-03-21 con datos reales de NocoDB API.*
*Base: Unaluka Flow — 39 tablas, 113,700+ registros.*
