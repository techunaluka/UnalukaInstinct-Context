# SCHEMA SQL COMPLETO — Unaluka Group ERP

**Fecha:** 2026-03-21
**Fuente:** 42 archivos Excel (342+ hojas) + NocoDB (39 tablas) + análisis de procesos
**Motor:** MySQL 8+ (compatible con NocoDB PostgreSQL)
**Charset:** utf8mb4

---

## RESUMEN: 32 TABLAS EN 8 BLOQUES

| Bloque | Tablas | Propósito |
|--------|--------|-----------|
| CORE | 8 | Ordenes, items, compras, trackings, embarques, despachos |
| PRODUCTO | 3 | SKU master, categorías, pricing |
| FINANCIERO | 7 | Pagos, cashflow, conciliaciones, liquidaciones, impuestos |
| LOGISTICA | 3 | WHR, consignatarios, viajeros |
| OPERACIONES | 3 | Incidencias, reviews, inventario |
| COMERCIAL | 3 | Metas, comisiones MKP, canales |
| RRHH | 2 | Empleados, asistencia |
| SISTEMA | 3 | Audit log, configuración, entidades legales |

---

## BLOQUE 1: CORE (8 tablas)

### 1.1 clients
```sql
CREATE TABLE clients (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  document_type   ENUM('DNI','CE','RUC') NOT NULL DEFAULT 'DNI',
  document_number VARCHAR(20) NOT NULL,
  first_name      VARCHAR(100),
  last_name       VARCHAR(100),
  full_name       VARCHAR(200),
  email           VARCHAR(150),
  phone           VARCHAR(20),
  birth_date      DATE,
  acquisition_channel VARCHAR(100),  -- "Como te enteraste"
  referral_email  VARCHAR(150),      -- "Recomienda a alguien"
  purchase_frequency_days INT,       -- Frecuencia de compra dias
  last_purchase_days INT,            -- Ultima compra dias
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_document (document_type, document_number)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 1.2 addresses
```sql
CREATE TABLE addresses (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  client_id       INT NOT NULL,
  label           VARCHAR(50),       -- "Casa", "Oficina"
  department      VARCHAR(50),       -- Departamento (Lima, Arequipa)
  province        VARCHAR(50),       -- Provincia
  district        VARCHAR(50),       -- Distrito
  address         TEXT,              -- Dirección completa
  street          VARCHAR(200),
  reference       TEXT,              -- Referencia para llegar
  maps_link       VARCHAR(500),      -- Link de Google Maps
  geo_lat         DECIMAL(10,7),
  geo_lng         DECIMAL(10,7),
  receiver_name   VARCHAR(200),      -- Persona que recibe
  receiver_dni    VARCHAR(20),
  receiver_phone  VARCHAR(20),
  special_instructions TEXT,
  shipping_id     VARCHAR(50),       -- ID interno envío
  is_default      BOOLEAN DEFAULT FALSE,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (client_id) REFERENCES clients(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 1.3 orders
```sql
CREATE TABLE orders (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  order_number    VARCHAR(20) GENERATED ALWAYS AS (CONCAT('UP', LPAD(id + 1000000, 7, '0'))) STORED,
  client_id       INT,
  address_id      INT,
  legal_entity_id INT,               -- FK a legal_entities
  seller          VARCHAR(10),        -- UL4, UL5, UL18...
  buyer           VARCHAR(10),        -- UL9, UL12...
  sales_channel   VARCHAR(30),        -- AG-UL-IN, WSP-UL-GL, RIP-AZ-ST...
  ad_channel      VARCHAR(50),        -- Canal de publicidad
  campaign        VARCHAR(100),       -- Campaña
  company         VARCHAR(50),        -- Unaluka Global, Aztra, Unaluka.com
  sale_type       VARCHAR(20),        -- Internacional, Stock, Local
  business_name   VARCHAR(200),       -- Razón Social
  ruc             VARCHAR(20),
  total_sale_pen  DECIMAL(12,2),      -- Total Soles
  total_sale_usd  DECIMAL(12,2),      -- Total Dólares
  shipping_cost   DECIMAL(10,2) DEFAULT 0,
  advance_payment DECIMAL(10,2) DEFAULT 0, -- Adelanto
  remaining_payment DECIMAL(10,2) DEFAULT 0, -- Restante
  payment_method  VARCHAR(50),        -- Yape, TI, Transferencia
  payment_type    ENUM('Total','Parcial','Contra Entrega'),
  document_type   ENUM('Ticket','Ticket/Boleta','Ticket/Factura','Factura') DEFAULT 'Ticket',
  shopify_order   VARCHAR(50),
  mkp_order_number VARCHAR(50),       -- Nro de orden de MKP
  quotation       VARCHAR(50),
  vip             BOOLEAN DEFAULT FALSE,
  order_status    ENUM('Activa','Cancelada','Completada') DEFAULT 'Activa',
  cancellation_reason VARCHAR(200),
  order_time      VARCHAR(10),        -- Horario Pedido (AM/PM)
  notes_commercial TEXT,
  notes_logistics TEXT,
  notes_admin     TEXT,
  notes_cancellation TEXT,
  post_sale_status VARCHAR(50),       -- Postventa
  coupon          VARCHAR(50),
  influencer      VARCHAR(100),
  b2b_flag        VARCHAR(20),
  deals_flag      BOOLEAN DEFAULT FALSE,
  mkp_payment     DECIMAL(10,2),
  promised_business_days INT,
  deadline_date   DATE,
  new_deadline_date DATE,
  delivery_date   DATETIME,
  completed_at    DATETIME,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_order_number (order_number),
  FOREIGN KEY (client_id) REFERENCES clients(id),
  FOREIGN KEY (address_id) REFERENCES addresses(id),
  FOREIGN KEY (legal_entity_id) REFERENCES legal_entities(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 1.4 order_items
```sql
CREATE TABLE order_items (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  order_id        INT NOT NULL,
  reference_code  VARCHAR(10),        -- Código de Compra (6-char: KFLEEE)
  sku             VARCHAR(20),
  sku_mkp         VARCHAR(30),        -- ASIN, SKU marketplace
  product_name    VARCHAR(500),
  description     TEXT,
  detail          VARCHAR(500),
  quantity        INT NOT NULL DEFAULT 1,
  -- Costos cotizados
  unit_cost_quoted_usd DECIMAL(10,2), -- $Costo Unitario Cotizado
  total_cost_quoted_usd DECIMAL(12,2),-- Costo Total $ x QTY
  taxes_usd       DECIMAL(10,2),
  shipping_usd    DECIMAL(10,2),
  unit_cost_total_usd DECIMAL(10,2),  -- Costo Total Unit $
  -- Precio de venta
  sale_price_pen  DECIMAL(12,2),      -- Venta S/
  sale_price_unit_pen DECIMAL(10,2),
  sale_price_no_igv DECIMAL(12,2),    -- Sin IGV
  -- Costos reales
  product_cost_pen DECIMAL(12,2),     -- COSTO_PRODUCTO
  import_cost_pen DECIMAL(12,2),      -- COSTO_IMPORTACION
  other_costs_pen DECIMAL(12,2),      -- OTROS_GASTOS
  cost_c2025_pen  DECIMAL(12,2),      -- Costo C2025
  peru_taxes      DECIMAL(10,2),      -- Impuestos en Peru
  operational_costs DECIMAL(10,2),    -- Costo gastos operativos
  -- Márgenes
  quoted_margin   DECIMAL(10,2),      -- Margen Cotizado
  actual_margin_pen DECIMAL(12,2),    -- Margen
  actual_margin_pct DECIMAL(5,2),     -- Margen %
  expected_margin DECIMAL(10,2),      -- Margen Esperado
  exchange_rate   DECIMAL(6,3),       -- Tipo de Cambio
  -- Producto
  product_link    VARCHAR(1000),
  purchase_type   ENUM('Internacional','Stock','Local') DEFAULT 'Internacional',
  transport_type  ENUM('Courier','Viajero'),
  shipping_type   VARCHAR(50),        -- Tipo de envio
  weight_kg       DECIMAL(8,2),
  division        ENUM('Beauty','Tech','Lifestyle and Living'),
  category_1      VARCHAR(100),
  category_2      VARCHAR(100),
  category_3      VARCHAR(100),
  category_4      VARCHAR(100),
  brand           VARCHAR(100),
  product_condition ENUM('NUEVO','USADO','REFURBISH') DEFAULT 'NUEVO',
  barcode         VARCHAR(50),
  asin            VARCHAR(20),
  product_allowed ENUM('Restringido','No Restringido'),
  serial_number   VARCHAR(100),
  -- Estado
  status          ENUM(
    'Validacion de Pago',
    'Pendiente Compra',
    'Comprado',
    'Pendiente Recompra',
    'Recomprado',
    'Compra Confirmada',
    'Almacen Extranjero',
    'En transito',
    'Canal Rojo',
    'Almacen Parcial',
    'Almacen Nacional',
    'En coordinacion',
    'Validacion Restante',
    'Facturado',
    'Pendiente Despacho',
    'En ruta',
    'Completado',
    'Cancelado',
    'Devuelto',
    'Observacion'
  ) DEFAULT 'Pendiente Compra',
  -- Control
  cancelled       BOOLEAN DEFAULT FALSE,
  cancellation_reason ENUM(
    'Cliente desistió de la compra',
    'Demora en envío del proveedor',
    'Error por parte del proveedor',
    'Orden creada por error',
    'Otros'
  ),
  priority_purchase BOOLEAN DEFAULT FALSE,
  customer_deadline DATE,
  warehouse_days  INT,                -- Días en Almacén
  tracking_code   VARCHAR(50),        -- Tracking courier USA
  store_name      VARCHAR(100),       -- Tienda
  days_remaining  INT,                -- COMPUTED: deadline - today
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (order_id) REFERENCES orders(id),
  INDEX idx_reference_code (reference_code),
  INDEX idx_sku (sku),
  INDEX idx_status (status),
  INDEX idx_order_id (order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 1.5 purchases
```sql
CREATE TABLE purchases (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  item_id         INT NOT NULL,
  invoice_number  VARCHAR(50),        -- Numero de Factura (Amazon: 112-XXX-XXX)
  purchase_link   VARCHAR(1000),
  store           VARCHAR(100),       -- Amazon, eBay, Nike, Sephora...
  supplier        VARCHAR(200),       -- Proveedor
  email_account   VARCHAR(100),       -- Email de compra
  credit_card     VARCHAR(10),        -- Últimos 4 dígitos
  country         VARCHAR(10) DEFAULT 'USA',
  buyer           VARCHAR(10),        -- UL9, UL12...
  -- Cantidades
  quantity_purchased INT NOT NULL,
  -- Costos
  unit_cost_usd   DECIMAL(10,2),
  subtotal_usd    DECIMAL(10,2),
  taxes_usd       DECIMAL(10,2) DEFAULT 0,
  shipping_usd    DECIMAL(10,2) DEFAULT 0,
  extra_costs_usd DECIMAL(10,2) DEFAULT 0,
  discount_usd    DECIMAL(10,2) DEFAULT 0,
  total_cost_usd  DECIMAL(12,2),      -- COMPUTED
  exchange_rate   DECIMAL(6,3),
  product_cost_pen DECIMAL(12,2),
  additional_lima_pen DECIMAL(10,2),
  import_cost_usd DECIMAL(10,2),
  total_import_pen DECIMAL(12,2),
  total_with_commission_pen DECIMAL(12,2),
  -- Estado
  purchase_status ENUM(
    'Pendiente Compra',
    'Comprado',
    'Pendiente Recompra',
    'Recomprado',
    'Compra Validada',
    'Almacen Extranjero'
  ) DEFAULT 'Pendiente Compra',
  reception_type  ENUM('Courier Extranjero','Viajero') DEFAULT 'Courier Extranjero',
  -- Tracking proveedor
  tracking_number VARCHAR(100),       -- Tracking USA
  tracking_invoice VARCHAR(100),
  courier_usa     VARCHAR(50),        -- Amazon, USPS, FedEx, UPS
  shipping_address VARCHAR(200),      -- Miami address
  shipping_city   VARCHAR(50),
  shipping_state  VARCHAR(10),
  shipping_zip    VARCHAR(20),
  -- On Hold
  on_hold         BOOLEAN DEFAULT FALSE,
  on_hold_reason  ENUM('Validación Tardía','Compra Despriorizada','Cotización Desfazada','Sin Stock en la Pag/ Preguntar al Cliente','Revisar Descripción y Costo'),
  on_hold_duration_hr DECIMAL(5,2),
  on_hold_reviews INT DEFAULT 0,
  on_hold_history TEXT,
  overcost_amount DECIMAL(10,2),
  overcost_reason VARCHAR(200),
  message_to_sales TEXT,
  -- Incidencia compra
  incident_type   VARCHAR(50),
  incident_followup ENUM('Pendiente','Proveedor Contactado','Reembolso','Reclamo Desestimado','Reembolso Parcial'),
  resolution_time_hrs DECIMAL(8,2),
  -- KPIs
  kpi_tracking    INT,
  kpi_fulfillment VARCHAR(20),
  savings_usd     DECIMAL(10,2),      -- Ahorro en Compras
  purchase_week   VARCHAR(10),        -- W02, W48
  purchase_year   INT,
  -- Fechas
  purchased_at    DATETIME,
  confirmed_at    DATETIME,
  warehouse_foreign_at DATETIME,
  repurchase_at   DATETIME,
  purchase_deadline DATETIME,         -- created_at + 2 days
  estimated_arrival_usa DATE,
  -- Guía/código
  guide           VARCHAR(50),
  -- Recompra
  repurchase_code VARCHAR(10),        -- Código Asociado Recompra
  repurchase_approved BOOLEAN DEFAULT FALSE,
  cancelled       BOOLEAN DEFAULT FALSE,
  recap_date      DATE,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (item_id) REFERENCES order_items(id),
  INDEX idx_item_id (item_id),
  INDEX idx_invoice (invoice_number),
  INDEX idx_tracking (tracking_number),
  INDEX idx_status (purchase_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 1.6 trackings
```sql
CREATE TABLE trackings (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  tracking_code   VARCHAR(20) GENERATED ALWAYS AS (CONCAT('IMP', LPAD(id + 1000000, 7, '0'))) STORED,
  purchase_id     INT NOT NULL,
  shipment_id     INT,               -- FK a shipments (se asigna al embarcar)
  whr_id          INT,               -- FK a warehouse_receipts
  -- Tracking
  tracking_number VARCHAR(100),
  tracking_invoice VARCHAR(100),
  tracking_bot    VARCHAR(100),       -- Bot-scraped tracking
  carrier         VARCHAR(50),
  -- Estado
  tracking_status ENUM(
    'Pendiente',
    'Compra Validada',
    'Almacen Extranjero',
    'Pendiente Embarque',
    'En Transito',
    'Detenciones',
    'Por Recepcionar',
    'Recepcionado',
    'Revision de Producto',
    'Pendiente Odoo',
    'Subido a Odoo'
  ) DEFAULT 'Pendiente',
  coincidence_usa BOOLEAN DEFAULT FALSE,
  -- Warehouse
  warehouse_code  VARCHAR(20),        -- WH code
  barcode_received VARCHAR(50),
  -- Embarque
  embarque_group  INT,
  embarque_quantity INT,
  embarque_cost   DECIMAL(10,2),
  -- Alexim
  alexim_tracking VARCHAR(50),
  alexim_register_date DATE,
  alexim_validation_date DATE,
  -- Viajero
  traveler_name   VARCHAR(100),
  scheduled_trip_date DATE,
  traveler_cost   DECIMAL(10,2),
  -- Costos seguimiento
  subtotal_usd    DECIMAL(10,2),
  taxes_usd       DECIMAL(10,2),
  shipping_cost_usd DECIMAL(10,2),
  extra_costs_usd DECIMAL(10,2),
  discount_usd    DECIMAL(10,2),
  total_usd       DECIMAL(12,2),
  total_pen       DECIMAL(12,2),
  exchange_rate   DECIMAL(6,3),
  import_cost_usd DECIMAL(10,2),
  additional_lima_pen DECIMAL(10,2),
  total_import_pen DECIMAL(12,2),
  -- Producto desglosado
  product_breakdown VARCHAR(500),
  serial_number   VARCHAR(100),
  brand           VARCHAR(100),
  quantity        INT,
  weight_kg       DECIMAL(8,2),
  volume          VARCHAR(20),
  -- Customs
  classification  ENUM('Permitido','Restringido'),
  consignee_code  VARCHAR(20),
  consignee_name  VARCHAR(200),
  consignee_dni   VARCHAR(20),
  consignee_reference VARCHAR(200),
  -- Documentos
  customs_document VARCHAR(50),
  translation     TEXT,
  model_article   VARCHAR(200),
  translated_article TEXT,
  homologation_code VARCHAR(50),
  item_alexim     INT,
  guide           VARCHAR(50),
  consolidated_code VARCHAR(50),
  -- Incidencia
  incident_type   ENUM('Producto Erróneo','Perdida/Robo','Estafa','Robo','Demora proveedor','Fallas técnicas','Producto dañado','Retraso proveedor','Compra errónea'),
  incident_status ENUM('Pendiente','Proveedor Contactado','Reembolso','Reclamo Desestimado','Reembolso Parcial'),
  incident_start_date DATETIME,
  -- Fechas
  purchase_date   DATE,
  estimated_arrival_usa DATE,
  warehouse_usa_validated DATE,
  shipment_date   DATE,
  arrival_date    DATE,
  warehouse_national_date DATE,
  customs_red_channel_date DATE,
  dispatch_date   DATE,
  delivery_date   DATE,
  detention_date  DATETIME,
  odoo_uploaded_date DATETIME,
  -- KPIs
  kpi_seguimiento INT,
  kpi_embarque    INT,
  kpi_embarque_llegada INT,
  kpi_almacen     INT,
  kpi_picking     INT,
  -- Control
  cancelled       BOOLEAN DEFAULT FALSE,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (purchase_id) REFERENCES purchases(id),
  FOREIGN KEY (shipment_id) REFERENCES shipments(id),
  FOREIGN KEY (whr_id) REFERENCES warehouse_receipts(id),
  INDEX idx_tracking_number (tracking_number),
  INDEX idx_purchase_id (purchase_id),
  INDEX idx_shipment_id (shipment_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 1.7 shipments
```sql
CREATE TABLE shipments (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  transport_document VARCHAR(30) UNIQUE, -- ALX244124379
  courier         VARCHAR(30),        -- Alexim, Firstclass, Serex, IMPOXP, MSL
  invoice_to      VARCHAR(200),       -- Entidad facturada (OLIND SAC)
  consignee       VARCHAR(200),
  -- Fechas
  etd             DATE,               -- Estimated Time of Departure
  eta             DATE,               -- Estimated Time of Arrival
  flight_date     DATE,               -- Programacion de vuelo
  arrival_date    DATE,
  instruction_date DATE,
  estimated_office_arrival DATE,
  -- Métricas
  gross_weight    DECIMAL(10,2),
  total_cases     INT,
  canal           ENUM('Verde','Rojo') DEFAULT 'Verde',
  -- Costos
  freight         DECIMAL(10,2),      -- Flete
  inspection      DECIMAL(10,2),      -- Inspección/Separación/Almacenaje
  gop             DECIMAL(10,2),      -- Gastos Operativos
  delivery_cost   DECIMAL(10,2),      -- Reparto
  total_cost      DECIMAL(12,2),
  total_guide_cost DECIMAL(12,2),     -- Total Guía
  commission_per_product DECIMAL(10,2),
  -- Pesos por marca
  weight_global   DECIMAL(8,2),
  weight_aztra    DECIMAL(8,2),
  weight_unaluka_com DECIMAL(8,2),
  -- Estado
  shipment_status ENUM('Preparando','Registrado','Embarcado','En Transito','En Aduana','Canal Rojo','Recibido') DEFAULT 'Preparando',
  -- Aprobación y pago
  approval_head   VARCHAR(50),
  payment_status  ENUM('Pendiente','Pagado','Rechazado') DEFAULT 'Pendiente',
  payment_date    DATE,
  payment_receipt VARCHAR(200),
  receipt_sent    BOOLEAN DEFAULT FALSE,
  -- Marca
  company         VARCHAR(50),        -- Brand
  notes_logistics TEXT,
  lead_time       INT,                -- Lead time in days
  month_embarque  VARCHAR(20),
  -- Trabajador
  external_worker VARCHAR(100),
  tax_adjustment  DECIMAL(10,2),
  registered      BOOLEAN DEFAULT FALSE,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_transport_doc (transport_document),
  INDEX idx_status (shipment_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 1.8 dispatches
```sql
CREATE TABLE dispatches (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  dispatch_code   VARCHAR(20) UNIQUE,  -- OLV_0016, SIM_0001
  order_id        INT NOT NULL,
  address_id      INT,
  -- Estado
  dispatch_status ENUM('Listo para Entrega','Picking y Packing','En Ruta','Completado','Incidencias de Envío','Logística Inversa','Pendiente Recojo') DEFAULT 'Listo para Entrega',
  incident_type   ENUM('Robo','Pérdida','Reagendado','Sin Stock'),
  -- Courier
  courier         ENUM('Olva','Logis Pro','We Go','Siman Xpress','Uber Flash','Recojo'),
  courier_tracking VARCHAR(50),
  courier_ticket  VARCHAR(50),
  courier_comment TEXT,
  -- Envío
  shipping_value  DECIMAL(10,2),
  weight_kg       INT DEFAULT 1,
  maps_link       VARCHAR(500),
  delivery_type   VARCHAR(50),        -- Domicilio, Recojo, Contra Entrega, Agencia
  packaging_type  VARCHAR(20),        -- Paquete, Sobre
  -- Etiqueta
  label_generated BOOLEAN DEFAULT FALSE,
  -- Olva
  olva_cost       DECIMAL(10,2),
  olva_invoice    VARCHAR(50),
  olva_order_service VARCHAR(50),
  -- Fotos
  photo_before_url VARCHAR(500),
  photo_delivery_url VARCHAR(500),
  -- Validación
  culmination_validated BOOLEAN DEFAULT FALSE,
  receiving_person VARCHAR(200),
  -- Review
  review_sent     BOOLEAN DEFAULT FALSE,
  review_status   VARCHAR(50),
  review_sent_at  DATETIME,
  -- Fechas
  dispatch_date   DATETIME,
  picking_date    DATETIME,
  in_route_date   DATETIME,
  completed_date  DATETIME,
  customer_delivery_date DATE,
  delivery_deadline DATE,
  incident_date   DATETIME,
  inverse_logistics_date DATETIME,
  -- Correlativo
  correlativo     VARCHAR(20),
  month           VARCHAR(20),
  company         VARCHAR(50),
  sales_channel   VARCHAR(30),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (order_id) REFERENCES orders(id),
  FOREIGN KEY (address_id) REFERENCES addresses(id),
  INDEX idx_order_id (order_id),
  INDEX idx_status (dispatch_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 1.9 dispatch_items
```sql
CREATE TABLE dispatch_items (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  dispatch_id     INT NOT NULL,
  item_id         INT NOT NULL,
  quantity_dispatched INT NOT NULL,
  serial_number   VARCHAR(100),
  sku             VARCHAR(20),
  product_name    VARCHAR(500),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (dispatch_id) REFERENCES dispatches(id),
  FOREIGN KEY (item_id) REFERENCES order_items(id),
  INDEX idx_dispatch (dispatch_id),
  INDEX idx_item (item_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

---

## BLOQUE 2: PRODUCTO (3 tablas)

### 2.1 sku_master
```sql
CREATE TABLE sku_master (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  sku             VARCHAR(20) NOT NULL UNIQUE,
  product_name    VARCHAR(500) NOT NULL,
  description     TEXT,
  model           VARCHAR(200),
  barcode         VARCHAR(50),
  asin            VARCHAR(20),
  brand           VARCHAR(100),
  product_condition ENUM('Nuevo','Usado','Open Box','Refurbish') DEFAULT 'Nuevo',
  division        ENUM('Beauty','Tech','Lifestyle and Living'),
  category_1      VARCHAR(100),
  category_2      VARCHAR(100),
  category_3      VARCHAR(100),
  category_4      VARCHAR(100),
  -- Pricing
  avg_cost_usd    DECIMAL(10,2),
  avg_cost_pen    DECIMAL(10,2),
  list_price_pen  DECIMAL(10,2),
  -- Marketplace SKUs
  sku_agora       VARCHAR(30),
  sku_real_plaza  VARCHAR(30),
  sku_saga        VARCHAR(30),
  sku_ripley      VARCHAR(30),
  upc_real_plaza  VARCHAR(30),
  -- Control
  expiration_months INT,
  link            VARCHAR(1000),
  erp_system      ENUM('Odoo','Bsale'),
  company         VARCHAR(50),        -- Lukear, Saltalto, Olind
  status          ENUM('Activo','Inactivo','Subido','Eliminado') DEFAULT 'Activo',
  registered_at   DATE,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_barcode (barcode),
  INDEX idx_asin (asin),
  INDEX idx_brand (brand),
  INDEX idx_division (division)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 2.2 categories
```sql
CREATE TABLE categories (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  division        VARCHAR(50) NOT NULL,  -- Beauty, Tech, Lifestyle and Living
  category_1      VARCHAR(100) NOT NULL,
  category_2      VARCHAR(100),
  category_3      VARCHAR(100),
  category_4      VARCHAR(100),
  UNIQUE KEY uk_cat_path (division, category_1, category_2, category_3, category_4)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 2.3 pricing_rules
```sql
CREATE TABLE pricing_rules (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  sku             VARCHAR(20) NOT NULL,
  channel         ENUM('Web','Directo','Agora','Ripley','MercadoLibre','Juntoz','Falabella','Yape') NOT NULL,
  -- Costos
  cost_usd        DECIMAL(10,2),
  tax_usd         DECIMAL(10,2),
  shipping_usa_usd DECIMAL(10,2),
  import_cost_usd DECIMAL(10,2),
  peru_taxes      DECIMAL(10,2),
  delivery_peru_usd DECIMAL(10,2),
  total_cost_usd  DECIMAL(12,2),
  -- Pricing
  margin_pct      DECIMAL(5,2),
  base_price_no_igv DECIMAL(12,2),
  igv             DECIMAL(10,2),
  base_price_with_igv DECIMAL(12,2),
  final_price     DECIMAL(12,2),
  -- Config
  shipping_type   ENUM('Courier','Viajero'),
  exchange_rate   DECIMAL(6,3),
  commission_pct  DECIMAL(5,2),
  status          ENUM('Activo','Inactivo','Revision') DEFAULT 'Activo',
  campaign        VARCHAR(100),
  revision_date   DATE,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_sku_channel (sku, channel),
  FOREIGN KEY (sku) REFERENCES sku_master(sku),
  INDEX idx_channel (channel)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

---

## BLOQUE 3: FINANCIERO (7 tablas)

### 3.1 payments
```sql
CREATE TABLE payments (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  order_id        INT NOT NULL,
  payment_date    DATETIME,
  amount          DECIMAL(12,2) NOT NULL,
  currency        ENUM('PEN','USD') DEFAULT 'PEN',
  method          VARCHAR(50),        -- Yape, BCP, Transferencia, PayPal
  bank            VARCHAR(50),
  operation_code  VARCHAR(50),
  payment_type    ENUM('Pago Regular','Pago en 2 partes','Contra Entrega') DEFAULT 'Pago Regular',
  deposit_type    ENUM('Adelanto','Restante','Total'),
  status          ENUM('Pendiente','Validado','Rechazado') DEFAULT 'Pendiente',
  exchange_rate   DECIMAL(6,3),
  receipt_url     VARCHAR(500),
  client_receipt_url VARCHAR(500),
  verified        BOOLEAN DEFAULT FALSE,
  commercial_name VARCHAR(200),
  journal         VARCHAR(50),        -- Diario contable
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (order_id) REFERENCES orders(id),
  INDEX idx_order (order_id),
  INDEX idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 3.2 invoices
```sql
CREATE TABLE invoices (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  order_id        INT,
  legal_entity_id INT NOT NULL,
  -- Documento
  document_code   VARCHAR(50),        -- "(01) SA - TICKET AZTRA STOCK - (TL03)"
  document_type   VARCHAR(50),        -- "F TL03-00009409"
  document_number VARCHAR(30),
  document_date   DATE,
  -- Financiero
  company         VARCHAR(50),        -- Marca/Brand
  product_service VARCHAR(500),
  purchase_type   ENUM('STOCK','INTERNACIONAL'),
  -- Costos
  total_cost      DECIMAL(12,2),
  product_cost    DECIMAL(12,2),
  courier_cost    DECIMAL(12,2),
  traveler_cost   DECIMAL(12,2),
  other_expenses  DECIMAL(12,2),
  gross_cost      DECIMAL(12,2),
  -- Ingresos
  tax_base        DECIMAL(12,2),      -- Base imponible
  product_price   DECIMAL(12,2),      -- Precio producto
  import_revenue  DECIMAL(12,2),      -- Ingreso importación
  gross_revenue   DECIMAL(12,2),
  sale_status     VARCHAR(50),
  -- Márgenes
  gross_margin_pen DECIMAL(12,2),
  gross_margin_pct DECIMAL(5,2),
  gross_margin_category VARCHAR(50),
  commission_pct  DECIMAL(5,2),
  commission_value DECIMAL(12,2),
  net_revenue     DECIMAL(12,2),
  net_cost        DECIMAL(12,2),
  net_margin_pen  DECIMAL(12,2),
  net_margin_pct  DECIMAL(5,2),
  sales_expense   DECIMAL(12,2),
  -- Cliente
  quantity        INT,
  client_name     VARCHAR(200),
  client_document VARCHAR(20),
  client_email    VARCHAR(150),
  client_phone    VARCHAR(20),
  district        VARCHAR(50),
  city            VARCHAR(50),
  -- Canal
  ad_channel      VARCHAR(100),
  sales_channel   VARCHAR(50),
  generic_channel VARCHAR(50),
  channel_code    VARCHAR(30),
  -- Producto
  sku             VARCHAR(20),
  barcode         VARCHAR(50),
  product_type    VARCHAR(20),        -- Producto/Servicio
  ticket_class    VARCHAR(30),        -- High Level, etc.
  ticket_range    VARCHAR(30),        -- "1. (0 - 500>"
  seller          VARCHAR(50),
  -- Control
  payment_status  ENUM('Pagadas','No pagadas'),
  delivery_status VARCHAR(50),
  purchase_order  VARCHAR(50),
  reversed        BOOLEAN DEFAULT FALSE,
  error_status    VARCHAR(200),
  error_responsible VARCHAR(100),
  month           VARCHAR(20),
  month_number    INT,
  quarter         VARCHAR(10),
  year            INT,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (order_id) REFERENCES orders(id),
  FOREIGN KEY (legal_entity_id) REFERENCES legal_entities(id),
  INDEX idx_document_number (document_number),
  INDEX idx_order (order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 3.3 cashflow_entries
```sql
CREATE TABLE cashflow_entries (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  legal_entity_id INT NOT NULL,
  account_name    VARCHAR(50),        -- "bcp dol 7174", "ibk sol lukear"
  month           VARCHAR(20),
  entry_date      DATE NOT NULL,
  concept         VARCHAR(500),
  amount_pen      DECIMAL(12,2),
  amount_usd      DECIMAL(12,2),
  real_amount     DECIMAL(12,2),
  branch_code     VARCHAR(20),
  operation_number VARCHAR(50),
  company         VARCHAR(50),        -- Brand/marca
  movement_type   ENUM('Ingreso','Egreso') NOT NULL,
  cashflow_group  VARCHAR(100),       -- Software, Ventas Directas, etc.
  subgroup_1      VARCHAR(100),
  subgroup_2      VARCHAR(100),
  expense_type    ENUM('Fijo mensual','Variable','Unico'),
  receipt         VARCHAR(200),
  justification   TEXT,
  comment         TEXT,
  report_month    VARCHAR(20),
  year            INT,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (legal_entity_id) REFERENCES legal_entities(id),
  INDEX idx_date (entry_date),
  INDEX idx_entity (legal_entity_id),
  INDEX idx_type (movement_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 3.4 bank_reconciliations
```sql
CREATE TABLE bank_reconciliations (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  legal_entity_id INT NOT NULL,
  bank_account    VARCHAR(50) NOT NULL, -- "Bcp Soles 2060"
  bank_name       VARCHAR(30),         -- BCP, IBK, BBVA, BofA
  currency        ENUM('PEN','USD') NOT NULL,
  month           VARCHAR(20),
  entry_date      DATE NOT NULL,
  concept         VARCHAR(500),
  amount          DECIMAL(12,2),
  balance         DECIMAL(12,2),
  branch_code     VARCHAR(20),
  operation_number VARCHAR(50),
  movement_number VARCHAR(20),
  company         VARCHAR(50),        -- Brand
  movement_type   ENUM('Ingreso','Egreso') NOT NULL,
  receipt         VARCHAR(200),
  justification   TEXT,
  justification_link VARCHAR(500),
  cashflow_group  VARCHAR(100),
  subgroup_1      VARCHAR(100),
  subgroup_2      VARCHAR(100),
  ticket_comprobante VARCHAR(50),
  reconciled      BOOLEAN DEFAULT FALSE,
  report_month    VARCHAR(20),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (legal_entity_id) REFERENCES legal_entities(id),
  INDEX idx_account (bank_account),
  INDEX idx_date (entry_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 3.5 credit_card_transactions
```sql
CREATE TABLE credit_card_transactions (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  card_last_four  VARCHAR(10) NOT NULL,
  card_holder     VARCHAR(100),
  bank            VARCHAR(30),        -- BCP, BofA, Discover, Citibank
  card_type       VARCHAR(50),        -- Signature, Infinite, Travel
  country         ENUM('PE','US') NOT NULL,
  month           VARCHAR(20),
  entry_date      DATE NOT NULL,
  concept         VARCHAR(500),
  amount_usd      DECIMAL(12,2),
  amount_pen      DECIMAL(12,2),
  company         VARCHAR(50),        -- Brand
  movement_type   ENUM('Compras','Pago tc','Devolucion','Gasto financiero','Gastos USA'),
  justification   VARCHAR(500),       -- Amazon order ID, etc.
  recognized      BOOLEAN DEFAULT TRUE,
  report_month    VARCHAR(20),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_card (card_last_four),
  INDEX idx_date (entry_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 3.6 courier_settlements
```sql
CREATE TABLE courier_settlements (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  shipment_id     INT,
  courier         VARCHAR(30) NOT NULL, -- Alexim, Firstclass, Serex, IMPOXP, MSL
  transport_document VARCHAR(30),
  consignee       VARCHAR(200),
  flight_date     DATE,
  etd             DATE,
  eta             DATE,
  gross_weight    DECIMAL(10,2),
  cases           INT,
  -- Costos
  freight         DECIMAL(10,2),
  inspection      DECIMAL(10,2),
  gop             DECIMAL(10,2),
  delivery_cost   DECIMAL(10,2),
  category        VARCHAR(50),
  total           DECIMAL(12,2),
  total_guide     DECIMAL(12,2),
  -- Delivery
  delivery_address VARCHAR(200),
  delivery_district VARCHAR(50),
  -- Pesos por marca
  weight_global   DECIMAL(8,2),
  weight_aztra    DECIMAL(8,2),
  weight_unaluka_com DECIMAL(8,2),
  -- Costos por marca
  cost_global_usd DECIMAL(10,2),
  cost_aztra_usd  DECIMAL(10,2),
  cost_unaluka_com_usd DECIMAL(10,2),
  -- Aprobación
  approval_head   VARCHAR(50),
  payment_status  ENUM('Pendiente','Pagado','Rechazado') DEFAULT 'Pendiente',
  payment_date    DATE,
  payment_receipt VARCHAR(200),
  receipt_sent    BOOLEAN DEFAULT FALSE,
  company         VARCHAR(50),
  notes           TEXT,
  lead_time       INT,
  month_embarque  VARCHAR(20),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (shipment_id) REFERENCES shipments(id),
  INDEX idx_transport_doc (transport_document),
  INDEX idx_courier (courier)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 3.7 customs_holds
```sql
CREATE TABLE customs_holds (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  shipment_id     INT,
  order_id        INT,
  reference_code  VARCHAR(10),        -- Código de Compra
  courier         VARCHAR(30),
  canal           ENUM('Rojo') DEFAULT 'Rojo',
  classification  VARCHAR(50),
  consignee_code  VARCHAR(20),
  consignee       VARCHAR(200),
  reference       VARCHAR(200),
  product         VARCHAR(500),
  invoice_detail  VARCHAR(200),
  quantity        INT,
  link            VARCHAR(1000),
  status          VARCHAR(50),
  company         VARCHAR(50),
  -- Financiero
  concept         VARCHAR(200),
  amount_usd      DECIMAL(10,2),
  exchange_rate   DECIMAL(6,3),
  amount_pen      DECIMAL(10,2),
  -- Pago
  payment_status  ENUM('Pendiente','Pagado','Rechazado') DEFAULT 'Pendiente',
  payment_date    DATE,
  payment_receipt VARCHAR(200),
  receipt_sent    BOOLEAN DEFAULT FALSE,
  approval_head   VARCHAR(50),
  reason          TEXT,
  -- Liquidación
  liquidation     VARCHAR(50),
  dam             VARCHAR(50),        -- Declaración Aduanera de Mercancías
  guide           VARCHAR(50),
  shipment_date   DATE,
  month           VARCHAR(20),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (shipment_id) REFERENCES shipments(id),
  FOREIGN KEY (order_id) REFERENCES orders(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

---

## BLOQUE 4: LOGISTICA (3 tablas)

### 4.1 warehouse_receipts
```sql
CREATE TABLE warehouse_receipts (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  whr_code        VARCHAR(20) NOT NULL UNIQUE, -- WR0870957
  storage         VARCHAR(50),
  status          ENUM('Pending','Shipped','Received','Delivered') DEFAULT 'Pending',
  whr_date        DATE,
  tracking_number VARCHAR(100),
  house_number    VARCHAR(50),
  customs_reference VARCHAR(50),
  consignee       VARCHAR(200),
  reference       VARCHAR(200),
  shipper         VARCHAR(200),
  total_cases     INT,
  weight_kg       DECIMAL(10,2),
  volume          DECIMAL(10,2),
  po_number       VARCHAR(50),
  so_number       VARCHAR(50),
  fob_value       DECIMAL(12,2),
  difference      DECIMAL(10,2),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_whr_code (whr_code),
  INDEX idx_tracking (tracking_number)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 4.2 consignees
```sql
CREATE TABLE consignees (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  dni             VARCHAR(20) NOT NULL,
  ruc             VARCHAR(20),
  full_name       VARCHAR(200),
  address         VARCHAR(500),
  district        VARCHAR(50),
  province        VARCHAR(50),
  dni_expiry_date DATE,
  dni_enabled     BOOLEAN DEFAULT TRUE,
  ruc_enabled     BOOLEAN DEFAULT TRUE,
  days_validity   INT,
  dni_front_url   VARCHAR(500),
  dni_back_url    VARCHAR(500),
  usage_count_dni INT DEFAULT 0,
  usage_count_ruc INT DEFAULT 0,
  company         VARCHAR(50),        -- UL, Aztra
  notes           TEXT,
  registered_at   DATE,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_dni (dni),
  INDEX idx_ruc (ruc)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 4.3 traveler_payments
```sql
CREATE TABLE traveler_payments (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  payment_code    VARCHAR(20) UNIQUE,  -- PAGV00001 / VJ00001
  order_id        INT,
  reference_code  VARCHAR(10),
  traveler_name   VARCHAR(200),
  traveler_dni    VARCHAR(20),
  route           VARCHAR(100),       -- "Florida - Lima"
  service_type    VARCHAR(200),       -- "Traída de Productos"
  requested_by    VARCHAR(100),
  month           VARCHAR(20),
  -- Financiero
  amount          DECIMAL(10,2),
  currency        ENUM('USD','PEN'),
  payment_method  VARCHAR(50),        -- Transferencia, Yape
  bank            VARCHAR(50),
  account_number  VARCHAR(50),
  cci             VARCHAR(50),
  -- Estado
  authorized_by   VARCHAR(100),
  payment_status  ENUM('Pendiente','Pagado','Rechazado') DEFAULT 'Pendiente',
  amount_paid     DECIMAL(10,2),
  payment_date    DATE,
  receipt_url     VARCHAR(500),
  exchange_rate   DECIMAL(6,3),
  notes           TEXT,
  invoice_number  VARCHAR(50),
  product_description TEXT,
  destination     VARCHAR(100),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (order_id) REFERENCES orders(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

---

## BLOQUE 5: OPERACIONES (3 tablas)

### 5.1 incidents
```sql
CREATE TABLE incidents (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  order_id        INT,
  item_id         INT,
  reference_code  VARCHAR(10),
  -- Incidencia
  incident_date   DATE,
  purchase_date   DATE,
  company         VARCHAR(50),        -- Brand
  sales_channel   VARCHAR(30),
  generic_channel VARCHAR(50),
  order_number    VARCHAR(50),        -- Puede ser UP o MKP order
  -- Tipo
  incident_group  ENUM('Compras','Almacen','Almacen USA','Despacho','Embarques','Proveedor','Viajero','Facturacion','MKP','Comercial'),
  incident_type   VARCHAR(100),       -- 20 tipos
  -- Financiero
  incident_value_usd DECIMAL(10,2),
  product_value_usd DECIMAL(10,2),
  incident_value_pen DECIMAL(12,2),
  product_value_pen DECIMAL(12,2),
  exchange_rate   DECIMAL(6,3),
  operational_cost DECIMAL(10,2),
  -- Producto
  product_name    VARCHAR(500),
  sku             VARCHAR(20),
  store           VARCHAR(100),
  -- Estado
  status          ENUM('En proceso','Gasto por aprobar','Gastos','No Debitado','Reembolsado') DEFAULT 'En proceso',
  responsible     VARCHAR(100),
  notes           TEXT,
  notes_logistics TEXT,
  notes_admin     TEXT,
  -- Reclamo
  invoice         VARCHAR(50),
  link            VARCHAR(1000),
  quantity        INT,
  courier         VARCHAR(50),
  problem_description TEXT,
  -- Penalidad
  penalty_reason  VARCHAR(200),
  penalty_amount  DECIMAL(10,2),
  liquidation_month VARCHAR(20),
  client_dni      VARCHAR(20),
  client_name     VARCHAR(200),
  pickup_type     VARCHAR(50),
  month           VARCHAR(20),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (order_id) REFERENCES orders(id),
  FOREIGN KEY (item_id) REFERENCES order_items(id),
  INDEX idx_order (order_id),
  INDEX idx_type (incident_group, incident_type),
  INDEX idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 5.2 reviews
```sql
CREATE TABLE reviews (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  dispatch_id     INT NOT NULL,
  dispatch_code   VARCHAR(20),
  -- Datos
  review_sent     BOOLEAN DEFAULT FALSE,
  review_sent_at  DATETIME,
  review_status   VARCHAR(50),
  bot_execution_at DATETIME,
  -- Contexto
  order_codes     JSON,               -- Array de UP codes
  reference_codes JSON,               -- Array de Códigos de Compra
  skus            JSON,               -- Array de SKUs
  products        JSON,               -- Array de productos
  client_name     VARCHAR(200),
  client_document VARCHAR(20),
  client_phone    VARCHAR(20),
  company         VARCHAR(50),
  department      VARCHAR(50),
  delivery_type   VARCHAR(50),
  delivery_date   DATE,
  deadline_date   DATE,
  delivered_on_time BOOLEAN,
  courier         VARCHAR(50),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (dispatch_id) REFERENCES dispatches(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 5.3 inventory_counts
```sql
CREATE TABLE inventory_counts (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  sku             VARCHAR(20) NOT NULL,
  count_date      DATE NOT NULL,
  -- Conteos
  stock_odoo      INT,               -- Sistema
  stock_physical  INT,               -- Físico
  stock_difference INT,              -- Diferencia
  -- Ventas
  daily_sales_qty DECIMAL(5,2),
  weekly_sales_qty DECIMAL(5,2),
  weekly_sales_pct DECIMAL(5,2),
  -- Reposición
  replenishment_needed INT,
  recommendation  TEXT,
  -- Control
  entry_type      ENUM('Stock','Internacional'),
  company         VARCHAR(50),        -- LUKEAR, SALTALTO
  category        VARCHAR(100),
  cost_total_pen  DECIMAL(12,2),
  cost_approx_pen DECIMAL(10,2),
  warehouse_days  INT,
  product_status  VARCHAR(50),        -- Con Caja, Sin Caja
  product_name    VARCHAR(500),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (sku) REFERENCES sku_master(sku),
  UNIQUE KEY uk_sku_date (sku, count_date),
  INDEX idx_date (count_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

---

## BLOQUE 6: COMERCIAL (3 tablas)

### 6.1 sales_targets
```sql
CREATE TABLE sales_targets (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  year            INT NOT NULL,
  month           INT NOT NULL,
  seller          VARCHAR(50) NOT NULL,
  company         VARCHAR(50),        -- Unaluka Global, Aztra, Unaluka.com
  channel         VARCHAR(50),        -- Internacional, MKP Internacional, MKP Stock, Web, B2B
  division        ENUM('Beauty','Tech','Lifestyle and Living'),
  -- Metas
  target_revenue_pen DECIMAL(12,2),
  target_units    INT,
  actual_revenue_pen DECIMAL(12,2),
  actual_units    INT,
  achievement_pct DECIMAL(5,2),
  -- Comisión
  commission_tier VARCHAR(20),        -- 95-99.9%, 100-109.9%, etc.
  commission_pct  DECIMAL(5,2),
  commission_pen  DECIMAL(10,2),
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_target (year, month, seller, company, channel, division)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 6.2 mkp_commissions
```sql
CREATE TABLE mkp_commissions (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  marketplace     VARCHAR(50) NOT NULL, -- Falabella, Ripley, MercadoLibre, etc.
  category        VARCHAR(100),
  commission_pct  DECIMAL(5,2) NOT NULL,
  additional_fees DECIMAL(5,2) DEFAULT 0,
  notes           VARCHAR(200),
  effective_date  DATE,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_mkp_cat (marketplace, category, effective_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 6.3 sales_channels
```sql
CREATE TABLE sales_channels (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  channel_code    VARCHAR(30) NOT NULL UNIQUE, -- AG-UL-IN, WSP-UL-GL
  channel_name    VARCHAR(100),       -- "Agora Unaluka Internacional"
  generic_group   VARCHAR(100),       -- "Unaluka.com MKP Internacional"
  company         VARCHAR(50),
  channel_type    ENUM('Web','MKP','Directo','B2B','Otro'),
  active          BOOLEAN DEFAULT TRUE,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

---

## BLOQUE 7: RRHH (2 tablas)

### 7.1 employees
```sql
CREATE TABLE employees (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  employee_code   VARCHAR(10),        -- UL4, UL12, etc.
  dni             VARCHAR(20) NOT NULL UNIQUE,
  full_name       VARCHAR(200) NOT NULL,
  area            ENUM('Administracion','Comercial','Logistica','Marketing','Tecnologia'),
  initial_position VARCHAR(100),
  current_position VARCHAR(100),
  promotion       VARCHAR(100),
  legal_entity_id INT,
  company_name    VARCHAR(50),        -- LUKEAR, SALTALTO, OLIND, BENGA
  status          ENUM('Vigente','No vigente') DEFAULT 'Vigente',
  hire_date       DATE,
  termination_date DATE,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (legal_entity_id) REFERENCES legal_entities(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 7.2 attendance_logs
```sql
CREATE TABLE attendance_logs (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  employee_id     INT NOT NULL,
  log_date        DATE NOT NULL,
  clock_in        DATETIME,
  clock_out       DATETIME,
  device_in       VARCHAR(50),        -- TimeStation-62
  device_out      VARCHAR(50),
  hours_worked    DECIMAL(5,2),
  is_late         BOOLEAN DEFAULT FALSE,
  late_minutes    INT DEFAULT 0,
  deduction       DECIMAL(10,2) DEFAULT 0,
  notes           TEXT,
  year            INT,
  month           INT,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (employee_id) REFERENCES employees(id),
  UNIQUE KEY uk_emp_date (employee_id, log_date),
  INDEX idx_date (log_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

---

## BLOQUE 8: SISTEMA (3 tablas)

### 8.1 legal_entities
```sql
CREATE TABLE legal_entities (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  name            VARCHAR(100) NOT NULL, -- LUKEAR SAC, SALTALTO SAC, OLIND SAC, BENGA SAC
  ruc             VARCHAR(20),
  brand           VARCHAR(50),        -- Unaluka Global, Aztra, etc.
  country         VARCHAR(10) DEFAULT 'PE',
  -- Cuentas bancarias (referencia)
  bank_accounts   JSON,               -- Array de {bank, account, currency}
  active          BOOLEAN DEFAULT TRUE,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 8.2 audit_log
```sql
CREATE TABLE audit_log (
  id              BIGINT AUTO_INCREMENT PRIMARY KEY,
  entity_type     VARCHAR(50) NOT NULL, -- 'order_item', 'purchase', 'tracking', etc.
  entity_id       INT NOT NULL,
  field_changed   VARCHAR(100),
  old_value       TEXT,
  new_value       TEXT,
  changed_by      VARCHAR(50),        -- Employee code or 'system'
  change_reason   VARCHAR(200),
  -- Timestamps de cada estado (del TimeStamp sheet)
  state_timestamp DATETIME,
  transition_days INT,                -- Días entre estados
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_entity (entity_type, entity_id),
  INDEX idx_date (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 8.3 payment_requests
```sql
CREATE TABLE payment_requests (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  request_code    VARCHAR(20) UNIQUE,  -- VAR0001, REC0001, REP0001, COL00001
  request_type    ENUM('Pagos Varios','Reembolso Cliente','Reembolso Personal','Compra Local','Recompra') NOT NULL,
  -- Solicitante
  requested_by    VARCHAR(200),
  approved_by     VARCHAR(100),
  -- Detalle
  concept         TEXT,
  amount          DECIMAL(12,2),
  currency        ENUM('PEN','USD') DEFAULT 'PEN',
  payment_method  VARCHAR(50),        -- Transferencia, Yape, Plin, Tarjeta
  bank_account    VARCHAR(50),
  account_holder  VARCHAR(200),
  company         VARCHAR(50),        -- Marca
  -- Orden relacionada (si aplica)
  order_number    VARCHAR(200),       -- Puede ser múltiples UPs
  reference_code  VARCHAR(10),
  client_name     VARCHAR(200),
  client_dni      VARCHAR(20),
  -- Estado
  status          ENUM('Pendiente','Pagado','Rechazado') DEFAULT 'Pendiente',
  payment_date    DATE,
  receipt_url     VARCHAR(500),
  max_payment_date DATE,
  exchange_rate   DECIMAL(6,3),
  -- Reembolso cliente
  original_deposit_date DATE,
  original_bank   VARCHAR(50),
  refund_reason   TEXT,
  refund_deadline VARCHAR(20),        -- "1 día hábil", "5 días hábiles"
  -- Reembolso personal
  expense_date    DATE,
  boleta_factura  VARCHAR(100),
  receipt_upload_url VARCHAR(500),
  notes           TEXT,
  order_seq       INT,
  created_at      DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_type (request_type),
  INDEX idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

---

## INDICES ADICIONALES PARA PERFORMANCE

```sql
-- Búsquedas frecuentes
CREATE INDEX idx_orders_channel ON orders(sales_channel);
CREATE INDEX idx_orders_company ON orders(company);
CREATE INDEX idx_orders_seller ON orders(seller);
CREATE INDEX idx_orders_created ON orders(created_at);
CREATE INDEX idx_items_division ON order_items(division);
CREATE INDEX idx_items_brand ON order_items(brand);
CREATE INDEX idx_purchases_buyer ON purchases(buyer);
CREATE INDEX idx_purchases_store ON purchases(store);
CREATE INDEX idx_trackings_status ON trackings(tracking_status);
CREATE INDEX idx_dispatches_courier ON dispatches(courier);

-- JOINs principales (el query maestro)
CREATE INDEX idx_items_order_status ON order_items(order_id, status);
CREATE INDEX idx_purchases_item ON purchases(item_id, purchase_status);
CREATE INDEX idx_trackings_purchase ON trackings(purchase_id, tracking_status);
CREATE INDEX idx_dispatch_items_compound ON dispatch_items(dispatch_id, item_id);
```

---

## VISTA MAESTRO (reemplaza Items Status de 181 cols)

```sql
CREATE OR REPLACE VIEW v_master_operations AS
SELECT
  o.id AS order_id,
  o.order_number,
  o.seller,
  o.sales_channel,
  o.company,
  o.order_status,
  o.vip,
  o.total_sale_pen,
  o.created_at AS order_date,

  oi.id AS item_id,
  oi.reference_code,
  oi.product_name,
  oi.sku,
  oi.quantity,
  oi.status AS item_status,
  oi.division,
  oi.category_1,
  oi.brand,
  oi.purchase_type,
  oi.sale_price_pen,
  oi.actual_margin_pct,
  oi.customer_deadline,

  p.id AS purchase_id,
  p.invoice_number,
  p.purchase_status,
  p.buyer,
  p.store AS purchase_store,
  p.total_cost_usd,
  p.purchased_at,
  p.on_hold,

  t.id AS tracking_id,
  t.tracking_number,
  t.tracking_status,
  t.warehouse_code,
  t.barcode_received,

  s.transport_document,
  s.shipment_status,
  s.eta,

  d.dispatch_code,
  d.dispatch_status,
  d.courier,
  d.courier_tracking,

  c.full_name AS client_name,
  c.phone AS client_phone,
  c.email AS client_email,
  c.document_number AS client_dni,

  a.district,
  a.province,
  a.department,
  a.address

FROM order_items oi
  JOIN orders o ON oi.order_id = o.id
  LEFT JOIN purchases p ON p.item_id = oi.id
  LEFT JOIN trackings t ON t.purchase_id = p.id
  LEFT JOIN shipments s ON t.shipment_id = s.id
  LEFT JOIN dispatch_items di ON di.item_id = oi.id
  LEFT JOIN dispatches d ON di.dispatch_id = d.id
  LEFT JOIN clients c ON o.client_id = c.id
  LEFT JOIN addresses a ON o.address_id = a.id;
```

---

## RESUMEN FINAL

| Bloque | Tablas | Total Campos |
|--------|--------|-------------|
| Core | 9 | ~320 |
| Producto | 3 | ~55 |
| Financiero | 7 | ~220 |
| Logística | 3 | ~65 |
| Operaciones | 3 | ~80 |
| Comercial | 3 | ~35 |
| RRHH | 2 | ~30 |
| Sistema | 3 | ~55 |
| **TOTAL** | **33 tablas** | **~860 campos** |

vs. **HOY:** 1 tabla de 181 campos + 38 tablas auxiliares sin relaciones + 342 hojas de Excel.

---

*Schema generado 2026-03-21 basado en análisis de 42 archivos Excel (212+ MB), 39 tablas NocoDB, y documentación de procesos.*
