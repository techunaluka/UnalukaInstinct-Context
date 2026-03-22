# RESUMEN: Base de Datos PostgreSQL Creada

**Fecha:** 2026-03-21
**Host:** unaluka-ultrainstinct-do-user-22892824-0.g.db.ondigitalocean.com:25060
**Database:** defaultdb | **Schema:** erp
**Engine:** PostgreSQL 18.3

---

## RESULTADO DE LA CREACION

| Elemento | Cantidad |
|----------|----------|
| **Tablas** | 34 |
| **Vista maestra** | 1 (v_master_operations) |
| **Enum types** | 42 |
| **Indices custom** | 76 |
| **Foreign keys** | 28 |
| **Unique constraints** | 16 |
| **Seed data** | 4 legal entities + 20 sales channels |

---

## INVENTARIO DE TABLAS CREADAS

### CORE (9 tablas)
| Tabla | Campos | FKs | Indices | Propósito |
|-------|--------|-----|---------|-----------|
| `erp.clients` | 14 | 0 | 1 unique | Clientes (DNI/RUC) |
| `erp.addresses` | 18 | 1 (clients) | 0 | Direcciones de entrega |
| `erp.orders` | 38 | 3 (clients, addresses, entities) | 7 | Pedidos (UP######) |
| `erp.order_items` | 46 | 1 (orders) | 7 | Líneas de pedido |
| `erp.purchases` | 53 | 1 (order_items) | 6 | Compras/facturas |
| `erp.trackings` | 63 | 3 (purchases, shipments, whr) | 4 | Seguimiento internacional |
| `erp.shipments` | 33 | 0 | 2 | Embarques/valijas |
| `erp.dispatches` | 36 | 2 (orders, addresses) | 3 | Despachos última milla |
| `erp.dispatch_items` | 7 | 2 (dispatches, order_items) | 2 | Items por despacho |

### PRODUCTO (3 tablas)
| Tabla | Campos | Propósito |
|-------|--------|-----------|
| `erp.sku_master` | 28 | Catálogo de productos (UL/UG/UD/AZ/AD) |
| `erp.pricing_rules` | 20 | Pricing multicanal (Web/MKP/Directo) |
| `erp.mkp_commissions` | 7 | Comisiones por marketplace |

### FINANCIERO (7 tablas)
| Tabla | Campos | Propósito |
|-------|--------|-----------|
| `erp.payments` | 17 | Pagos de clientes |
| `erp.invoices` | 58 | Facturas consolidadas con P&L |
| `erp.cashflow_entries` | 22 | Flujo de caja (ingresos/egresos) |
| `erp.bank_reconciliations` | 23 | Conciliación bancaria por entidad |
| `erp.credit_card_transactions` | 16 | Transacciones de tarjetas de crédito (16+ cards PE/US) |
| `erp.courier_settlements` | 33 | Liquidación couriers internacionales |
| `erp.customs_holds` | 29 | Canal rojo aduanas |

### LOGISTICA (3 tablas)
| Tabla | Campos | Propósito |
|-------|--------|-----------|
| `erp.warehouse_receipts` | 18 | WHR de Alexim Miami |
| `erp.consignees` | 18 | Consignatarios (DNI para aduanas) |
| `erp.traveler_payments` | 26 | Pagos a viajeros |

### OPERACIONES (3 tablas)
| Tabla | Campos | Propósito |
|-------|--------|-----------|
| `erp.incidents` | 36 | Incidencias (20 tipos, 10 grupos) |
| `erp.reviews` | 21 | Reviews post-entrega |
| `erp.inventory_counts` | 19 | Conteos semanales inventario |

### COMERCIAL (3 tablas)
| Tabla | Campos | Propósito |
|-------|--------|-----------|
| `erp.sales_targets` | 15 | Metas vendedor×marca×canal |
| `erp.mkp_commissions` | 7 | Comisiones marketplace |
| `erp.sales_channels` | 7 | Canales de venta (60 códigos) |

### RRHH (2 tablas)
| Tabla | Campos | Propósito |
|-------|--------|-----------|
| `erp.employees` | 14 | Directorio empleados |
| `erp.attendance_logs` | 14 | Asistencia biométrica |

### SISTEMA (4 tablas)
| Tabla | Campos | Propósito |
|-------|--------|-----------|
| `erp.legal_entities` | 7 | Entidades legales (LUKEAR, SALTALTO, OLIND, BENGA) |
| `erp.audit_log` | 11 | Historial de cambios de estado |
| `erp.payment_requests` | 29 | Solicitudes de pago/reembolso (VAR/REC/REP/COL) |
| `erp.stock_requests` | 18 | Solicitudes de compra stock (AR codes) |

---

## MAPEO COMPLETO: SHEETS → TABLAS DB

### Compras Internacional 2025/2026 (23+14 hojas)
| Hoja | → Tabla DB | Campos mapeados |
|------|-----------|-----------------|
| Internacional (100 cols) | `order_items` + `purchases` | Cols 0-18→order_items, cols 24-63→purchases |
| DataCompras (19 cols) | `purchases` | Fecha, factura, costos, tarjeta, comprador |
| Embarque2025 (16 cols) | `trackings` + `warehouse_receipts` | WR, tracking courier, peso, comisión |
| Matriz3.0 (24 cols) | `orders` + `order_items` | Nro pedido, cliente, categorías, costos |
| DataDespacho (4 cols) | `dispatch_items` | Código compra, SKU, fechas despacho |
| Tracking (28 cols) | `purchases` (Amazon bot data) | orderId, tracking, costos |
| Por recomprar (13 cols) | `purchases` (cancelled/repurchase) | Estado, modo detección |
| RecomprasUL2 (32 cols) | `purchases` + `payment_requests` | Recompras con modalidad |
| Coincidencia USA (3 cols) | `trackings.coincidence_usa` | Validación tracking match |
| Traveler2025 (7 cols) | `traveler_payments` | Viajero, comisión, delivery |
| H.Internacional2025 (8 cols) | `audit_log` (Odoo uploads) | Fecha, estado, SKU, pedido |
| Couriers (7 cols) | Referencia estática | Direcciones Miami |
| conexion de up (2 cols) | Relación `orders` ↔ `order_items` | Código Compra → UP |
| Cancelado, Info, KPI-UL15 | Referencia / metadata | No migrar — son vistas |

### Shipment Control 2025 (34 hojas)
| Hoja | → Tabla DB |
|------|-----------|
| Shipment (58 cols) | `trackings` + `shipments` |
| WHR (17 cols) | `warehouse_receipts` |
| Traveler (28 cols) | `traveler_payments` + `trackings` |
| H.Stock (16 cols) | `sku_master` |
| C2024-C2025 (81 cols) | `order_items` + `purchases` (histórico) |
| Consigner (10 cols) | `consignees` |
| ConsignatariosUL (19 cols) | `consignees` (Unaluka) |
| ConsignatariosAztra (19 cols) | `consignees` (Aztra) |
| Liquidaciones2.0/3.0 (6,600 rows) | `courier_settlements` |
| Guias Alexim (7 cols) | `shipments` (guías) |
| RestrictedProducts (7 cols) | Referencia — `order_items.product_allowed` |
| DataStatus2.0 (24 cols) | Vista — no migrar |
| Noco 2.0 (12 cols) | Puente NocoDB — no migrar |

### Envios Unaluka y Aztra (29 hojas)
| Hoja | → Tabla DB |
|------|-----------|
| Estructura Nueva (43 cols) | `dispatches` + `dispatch_items` |
| Info Envios (29 cols) | `dispatches` (pagos/costos) |
| Info Estatus Internacional (87 cols) | `order_items` (vista consolidada — no migrar, usar v_master) |
| Envios Olva (27 cols) | `dispatches` (Olva específico) |
| Reviews Summary (19 cols) | `reviews` |
| Import Serial (2 cols) | `order_items.serial_number` / `dispatch_items.serial_number` |
| Fechas Olva (17 cols) | `dispatches` (fechas Olva) |
| Base de Datos Olva (8 cols) | Referencia — tarifario por distrito |
| Info We Go (18 cols) | `dispatches` (We Go courier) |
| Costos Couriers (5 cols) | Referencia — tarifa por distrito |
| Base QR (6 cols) | `dispatches` (escaneo QR) |

### Avance de Ventas BD (25 hojas)
| Hoja | → Tabla DB |
|------|-----------|
| Status (77 cols) | `orders` + `order_items` (ventas consolidadas) |
| Ventas Consolidadas (38 cols) | `invoices` |
| Avance (13 cols) | `sales_targets` |
| Metodos de Pago (10 cols) | `payments` |
| Canales de venta (3 cols) | `sales_channels` |

### Status Internacional COMPLETO (64 hojas)
| Hoja | → Tabla DB |
|------|-----------|
| Status2025 (100 cols) | `orders` + `order_items` (master) |
| TimeStamp (47 cols) | `audit_log` (transiciones de estado) |
| C2025-TD (17 cols) | `invoices` (financiero) |
| SKU MKP (10 cols) | `sku_master` (marketplace SKUs) |
| Admin - Finanzas (12 cols) | `payments` + `orders` |
| UL2-Almacen (20 cols) | `inventory_counts` |
| Hoja 91 (76 cols) | Shopify export — no migrar |
| Tracking Olva (27 cols) | `dispatches` |
| H.Internacional2025 (8 cols) | `audit_log` |
| Categorias (5 cols) | `categories` |

### Facturas Consolidadas (36 hojas)
| Hoja | → Tabla DB |
|------|-----------|
| Q1/Q3/Q4/2025/2026 (61 cols) | `invoices` |
| C.INTERNACIONAL (16 cols) | `purchases` (costos importación) |
| C.STOCK (13 cols) | `purchases` (costos stock) |
| Viajeros (6 cols) | `traveler_payments` |
| categorias stock (4 cols) | `sku_master` (categorías) |

### Financieros (8 archivos)
| Archivo | → Tabla DB |
|---------|-----------|
| Cashflow 2025 (Data 2025: 39K rows) | `cashflow_entries` |
| Cashflow 2026 (Data 2026: 3.5K rows) | `cashflow_entries` |
| Conciliaciones Lukear (16 hojas, 9 cuentas) | `bank_reconciliations` |
| Conciliaciones Saltalto (6 hojas, 2 cuentas) | `bank_reconciliations` |
| Conciliaciones Olind (11 hojas, 5 cuentas + PayPal + BofA) | `bank_reconciliations` |
| Conciliaciones Benga (6 hojas, 2 cuentas) | `bank_reconciliations` |
| Conciliaciones Crédito (20 hojas, 16+ tarjetas) | `credit_card_transactions` |

### Otros (10 archivos)
| Archivo | → Tabla DB |
|---------|-----------|
| Incidencias Grupo (12 hojas) | `incidents` |
| Inventario Grupo (43 hojas) | `inventory_counts` |
| Code Library (17 hojas) | `sku_master` + `trackings` |
| Compras Stock (24 hojas) | `purchases` + `stock_requests` |
| Compras Stock Aztra (14 hojas) | `purchases` + `stock_requests` |
| Status Stock (21 hojas) | `orders` + `order_items` (stock) |
| Metas 2025 (14 hojas) | `sales_targets` |
| Pricing (3 archivos) | `pricing_rules` + `mkp_commissions` |
| Categorías 2026 (2 hojas) | `categories` |
| Tardanzas (24 hojas) | `employees` + `attendance_logs` |
| Pagos viajeros (3 hojas) | `traveler_payments` |
| Solicitudes pago/reembolso (3 archivos) | `payment_requests` |
| Compras locales/recompra (1 hoja) | `payment_requests` |
| Requerimientos Oficina (4 hojas) | `payment_requests` (tipo OF) |
| Envios MKP (2 hojas) | `dispatches` (MKP) |
| Cuentas UL (7 hojas) | `legal_entities` + referencia |

---

## OBSERVACIONES Y PUNTOS DE ATENCION

### 1. Campos Generated/Computed
- `orders.order_number`: Generated column `'UP' || LPAD((id + 1000000)::TEXT, 7, '0')` — coincide con fórmula NocoDB
- `trackings.tracking_code`: Generated column `'IMP' || LPAD((id + 1000000)::TEXT, 7, '0')` — coincide con fórmula NocoDB
- **Nota:** Los IDs de la DB nueva NO coincidirán con los de NocoDB. Se necesita tabla de mapping durante migración.

### 2. Datos que NO se migran (solo estructura)
- Tablas dinámicas / pivots → el frontend las calcula
- Hojas IMPORTRANGE → son vistas en vivo que ahora serán queries
- Hojas de prueba (Hoja 37, 110, 112, prueba, temporal)
- Shopify exports (Hoja 91) → se lee directo de Shopify API
- Datos NocoDB puente (Noco 2.0) → ya no necesario

### 3. Mapeo de IDs: NocoDB → PostgreSQL
Durante la migración se necesitará:
```
nocodb_items_status.Id → order_items.id (mapping table)
nocodb_ordenes.Id → orders.id (mapping table)
nocodb_clientes.Id → clients.id (mapping table)
```
Recomendación: Agregar columna `nocodb_id` temporal en cada tabla core para rastrear el origen.

### 4. Datos duplicados entre archivos
Estos datos aparecen en 3+ archivos y solo se migran UNA vez:
- **Clientes** (DNI + nombre): migrar desde NocoDB ERP-Clientes (19,512)
- **SKUs**: migrar desde Code Library H.Stock (2,879) + H.Internacional (13,512)
- **Categorías**: migrar desde Categorías finales 2026 (2,003)
- **Canales de venta**: migrar desde Avance Ventas (60 canales) — ya seeded

### 5. Columnas que requieren limpieza ANTES de migrar
| Columna | Problema | Acción |
|---------|----------|--------|
| `Código de Barras` | Contiene SKU, ASIN, "false" | Limpiar: NULL si no es EAN/UPC válido |
| `Estado General del Pedido` | 21,274 en "Comprado" | Validar contra TimeStamp |
| `Divisiones` | 78% vacío (24,110 de 31,000) | Rellenar via match SKU→División |
| `Tarjeta` | Duplicados (YAPE/Yape/yape) | Normalizar |
| `Cancelado` | MultiSelect con "Activo"/"Cancelado" | Convertir a boolean |
| `Consignatario` | DNIs vencidos mezclados con vigentes | Filtrar por days_validity |

### 6. Entidades legales y sus cuentas bancarias
```
LUKEAR SAC:   BCP 2060(S/), BCP 5145($), IBK 9056(S/), IBK 9063($), BBVA, IBK 9574(S/), IBK 0691($)
SALTALTO SAC: BCP 5055(S/), BCP 7140($)
OLIND SAC:    BCP 9014(S/), BCP 2169($), IBK 2877(S/), IBK 2884($), BofA 0576($), PayPal
BENGA SAC:    BCP 8017(S/), BCP 6183($)
```
Total: 18 cuentas bancarias + PayPal + 16+ tarjetas de crédito

### 7. Shopify — Pendiente de validación
Se requiere cruzar órdenes con:
- **Unaluka store**: `shopify_order` en orders
- **Aztra store**: `mkp_order_number` en orders
Campos disponibles en Shopify export (Hoja 91): 76 columnas estándar Shopify CSV

### 8. Relación orders.order_number con NocoDB
```
NocoDB: "UP" + (1000000 + Id) → UP1000001, UP1000002...
PostgreSQL: "UP" + LPAD((id + 1000000), 7, '0') → UP1000001, UP1000002...
```
Las fórmulas coinciden. Pero si la migración no preserva IDs, los order_numbers cambiarán. **Se debe migrar preservando el ID original**.

---

## CONEXION DESDE EL BACKEND

### Credenciales para .env
```bash
# PostgreSQL — Unaluka ERP (nueva DB independiente)
ERP_PG_HOST=unaluka-ultrainstinct-do-user-22892824-0.g.db.ondigitalocean.com
ERP_PG_PORT=25060
ERP_PG_DATABASE=defaultdb
ERP_PG_SCHEMA=erp
ERP_PG_USERNAME=doadmin
ERP_PG_PASSWORD=${ERP_PG_PASSWORD}
ERP_PG_SSL_MODE=require
```

### TypeORM Config (NestJS)
```typescript
{
  type: 'postgres',
  host: process.env.ERP_PG_HOST,
  port: parseInt(process.env.ERP_PG_PORT),
  username: process.env.ERP_PG_USERNAME,
  password: process.env.ERP_PG_PASSWORD,
  database: process.env.ERP_PG_DATABASE,
  schema: process.env.ERP_PG_SCHEMA || 'erp',
  ssl: { rejectUnauthorized: false },
  synchronize: false,  // NEVER true in production
  entities: ['dist/modules/erp/entities/*.entity.js'],
}
```

---

## SIGUIENTE PASO: MIGRACION DE DATOS

Orden recomendado:
1. **categories** ← Categorías finales 2026 (2,003 rows)
2. **legal_entities** ← Ya seeded (4 rows)
3. **sales_channels** ← Ya seeded (20 rows, expandir a 60)
4. **employees** ← Tardanzas/Colaboradores (180 rows)
5. **sku_master** ← Code Library H.Stock + H.Internacional (~16,000 rows)
6. **clients** ← NocoDB ERP-Clientes (19,512 rows)
7. **addresses** ← NocoDB ERP-Direcciones (7,059 rows)
8. **consignees** ← Shipment Control Consignatarios (~5,465 rows)
9. **orders** ← NocoDB ERP-Ordenes (24,920 rows)
10. **order_items** ← NocoDB ERP-Items Status (31,000 rows) — LIMPIANDO datos
11. **purchases** ← Compras Internacional campos 📌 (~35,000 rows)
12. **trackings** ← Code Library Shipment + Embarque (~50,000 rows)
13. **warehouse_receipts** ← Shipment Control WHR (21,493 rows)
14. **shipments** ← Shipment Control Shipment (~500 valijas)
15. **dispatches** + **dispatch_items** ← Envios Estructura Nueva (12,765 rows)
16. **payments** ← Avance Ventas Métodos Pago (7,637 rows)
17. **invoices** ← Facturas Consolidadas (~17,000 rows)
18. **incidents** ← Incidencias (1,098 + reclamos + penalidades)
19. **Resto**: cashflow, reconciliaciones, tarjetas, inventory, reviews, etc.

---

*Resumen generado 2026-03-21. Schema: `erp` en `defaultdb` @ unaluka-ultrainstinct.*
