-- ============================================================
-- UNALUKA GROUP ERP — PostgreSQL Schema
-- Generated: 2026-03-21
-- Database: defaultdb @ unaluka-ultrainstinct (DigitalOcean)
-- Engine: PostgreSQL 18.3
-- ============================================================

-- ============================================================
-- PHASE 0: SETUP
-- ============================================================
SET client_encoding = 'UTF8';
SET timezone = 'America/Lima';

CREATE SCHEMA IF NOT EXISTS erp;
SET search_path TO erp, public;

-- ============================================================
-- PHASE 1: ENUM TYPES
-- ============================================================

-- Shared
CREATE TYPE erp.document_type AS ENUM ('DNI', 'CE', 'RUC', 'Pasaporte');
CREATE TYPE erp.currency_type AS ENUM ('PEN', 'USD');
CREATE TYPE erp.company_brand AS ENUM ('Unaluka Global', 'Unaluka.com', 'Aztra', 'Grupo Unaluka');
CREATE TYPE erp.division_type AS ENUM ('Beauty', 'Tech', 'Lifestyle and Living');
CREATE TYPE erp.payment_status AS ENUM ('Pendiente', 'Validado', 'Pagado', 'Rechazado');
CREATE TYPE erp.country_code AS ENUM ('PE', 'US', 'ES');

-- Orders
CREATE TYPE erp.order_status AS ENUM ('Activa', 'Cancelada', 'Completada');
CREATE TYPE erp.sale_type AS ENUM ('Internacional', 'Stock', 'Local');
CREATE TYPE erp.payment_type AS ENUM ('Total', 'Parcial', 'Contra Entrega');
CREATE TYPE erp.invoice_doc_type AS ENUM ('Ticket', 'Ticket/Boleta', 'Ticket/Factura', 'Factura', 'Boleta');

-- Items
CREATE TYPE erp.item_status AS ENUM (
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
  'Parcialmente Despachado',
  'En ruta',
  'Completado',
  'Cancelado',
  'Devuelto',
  'Observacion'
);
CREATE TYPE erp.purchase_item_type AS ENUM ('Internacional', 'Stock', 'Local');
CREATE TYPE erp.transport_type AS ENUM ('Courier', 'Viajero');
CREATE TYPE erp.product_condition AS ENUM ('Nuevo', 'Usado', 'Open Box', 'Refurbish');
CREATE TYPE erp.product_restriction AS ENUM ('Restringido', 'No Restringido');
CREATE TYPE erp.cancellation_reason AS ENUM (
  'Cliente desistio de la compra',
  'Demora en envio del proveedor',
  'Error por parte del proveedor',
  'Orden creada por error',
  'Sin stock proveedor',
  'Otros'
);

-- Purchases
CREATE TYPE erp.purchase_status AS ENUM (
  'Pendiente Compra',
  'Comprado',
  'Pendiente Recompra',
  'Recomprado',
  'Compra Validada',
  'Almacen Extranjero'
);
CREATE TYPE erp.reception_type AS ENUM ('Courier Extranjero', 'Viajero');
CREATE TYPE erp.on_hold_reason AS ENUM (
  'Validacion Tardia',
  'Compra Despriorizada',
  'Cotizacion Desfazada',
  'Sin Stock en la Pag',
  'Revisar Descripcion y Costo'
);
CREATE TYPE erp.incident_followup AS ENUM (
  'Pendiente',
  'Proveedor Contactado',
  'Reembolso',
  'Reclamo Desestimado',
  'Reembolso Parcial'
);

-- Trackings
CREATE TYPE erp.tracking_status AS ENUM (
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
);
CREATE TYPE erp.tracking_incident_type AS ENUM (
  'Producto Erroneo',
  'Perdida/Robo',
  'Estafa',
  'Robo',
  'Demora proveedor',
  'Fallas tecnicas',
  'Producto danado',
  'Retraso proveedor',
  'Compra erronea'
);
CREATE TYPE erp.customs_classification AS ENUM ('Permitido', 'Restringido');
CREATE TYPE erp.customs_channel AS ENUM ('Verde', 'Rojo');

-- Shipments
CREATE TYPE erp.shipment_status AS ENUM (
  'Preparando',
  'Registrado',
  'Embarcado',
  'En Transito',
  'En Aduana',
  'Canal Rojo',
  'Recibido'
);

-- Dispatches
CREATE TYPE erp.dispatch_status AS ENUM (
  'Listo para Entrega',
  'Picking y Packing',
  'En Ruta',
  'Completado',
  'Incidencias de Envio',
  'Logistica Inversa',
  'Pendiente Recojo'
);
CREATE TYPE erp.dispatch_incident AS ENUM ('Robo', 'Perdida', 'Reagendado', 'Sin Stock');
CREATE TYPE erp.courier_type AS ENUM ('Olva', 'Logis Pro', 'We Go', 'Siman Xpress', 'Uber Flash', 'Recojo');

-- Incidents
CREATE TYPE erp.incident_group AS ENUM (
  'Compras', 'Almacen', 'Almacen USA', 'Despacho', 'Embarques',
  'Proveedor', 'Viajero', 'Facturacion', 'MKP', 'Comercial'
);
CREATE TYPE erp.incident_status AS ENUM (
  'En proceso', 'Gasto por aprobar', 'Gastos', 'No Debitado', 'Reembolsado'
);

-- Financial
CREATE TYPE erp.cashflow_direction AS ENUM ('Ingreso', 'Egreso');
CREATE TYPE erp.expense_type AS ENUM ('Fijo mensual', 'Variable', 'Unico');
CREATE TYPE erp.cc_movement_type AS ENUM (
  'Compras', 'Pago tc', 'Devolucion', 'Gasto financiero', 'Gastos USA'
);
CREATE TYPE erp.invoice_payment_status AS ENUM ('Pagadas', 'No pagadas');

-- HR
CREATE TYPE erp.employee_status AS ENUM ('Vigente', 'No vigente');
CREATE TYPE erp.employee_area AS ENUM (
  'Administracion', 'Comercial', 'Logistica', 'Marketing', 'Tecnologia'
);

-- Payment Requests
CREATE TYPE erp.request_type AS ENUM (
  'Pagos Varios', 'Reembolso Cliente', 'Reembolso Personal', 'Compra Local', 'Recompra'
);

-- SKU
CREATE TYPE erp.sku_status AS ENUM ('Activo', 'Inactivo', 'Subido', 'Eliminado');
CREATE TYPE erp.erp_system AS ENUM ('Odoo', 'Bsale');

-- Pricing
CREATE TYPE erp.sales_channel_type AS ENUM ('Web', 'MKP', 'Directo', 'B2B', 'Otro');
CREATE TYPE erp.pricing_channel AS ENUM (
  'Web', 'Directo', 'Agora', 'Ripley', 'MercadoLibre', 'Juntoz', 'Falabella', 'Yape'
);

-- WHR
CREATE TYPE erp.whr_status AS ENUM ('Pending', 'Shipped', 'Received', 'Delivered');

-- ============================================================
-- PHASE 2: TABLES — SISTEMA (base tables, no FKs)
-- ============================================================

CREATE TABLE erp.legal_entities (
  id            SERIAL PRIMARY KEY,
  name          VARCHAR(100) NOT NULL,    -- LUKEAR SAC, SALTALTO SAC, OLIND SAC, BENGA SAC
  ruc           VARCHAR(20),
  brand         VARCHAR(50),
  country       erp.country_code DEFAULT 'PE',
  bank_accounts JSONB,                    -- [{bank, account, currency}]
  active        BOOLEAN DEFAULT TRUE,
  created_at    TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE erp.sales_channels (
  id            SERIAL PRIMARY KEY,
  channel_code  VARCHAR(30) NOT NULL UNIQUE,
  channel_name  VARCHAR(100),
  generic_group VARCHAR(100),
  company       erp.company_brand,
  channel_type  erp.sales_channel_type,
  active        BOOLEAN DEFAULT TRUE,
  created_at    TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE erp.categories (
  id            SERIAL PRIMARY KEY,
  division      VARCHAR(50) NOT NULL,
  category_1    VARCHAR(100) NOT NULL,
  category_2    VARCHAR(100),
  category_3    VARCHAR(100),
  category_4    VARCHAR(100),
  UNIQUE (division, category_1, category_2, category_3, category_4)
);

CREATE TABLE erp.employees (
  id              SERIAL PRIMARY KEY,
  employee_code   VARCHAR(10),
  dni             VARCHAR(20) NOT NULL UNIQUE,
  full_name       VARCHAR(200) NOT NULL,
  area            erp.employee_area,
  initial_position VARCHAR(100),
  current_position VARCHAR(100),
  promotion       VARCHAR(100),
  legal_entity_id INT REFERENCES erp.legal_entities(id),
  company_name    VARCHAR(50),
  status          erp.employee_status DEFAULT 'Vigente',
  hire_date       DATE,
  termination_date DATE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- PHASE 3: TABLES — PRODUCTO
-- ============================================================

CREATE TABLE erp.sku_master (
  id              SERIAL PRIMARY KEY,
  sku             VARCHAR(20) NOT NULL UNIQUE,
  product_name    VARCHAR(500) NOT NULL,
  description     TEXT,
  model           VARCHAR(200),
  barcode         VARCHAR(50),
  asin            VARCHAR(20),
  brand           VARCHAR(100),
  product_condition erp.product_condition DEFAULT 'Nuevo',
  division        erp.division_type,
  category_1      VARCHAR(100),
  category_2      VARCHAR(100),
  category_3      VARCHAR(100),
  category_4      VARCHAR(100),
  avg_cost_usd    NUMERIC(10,2),
  avg_cost_pen    NUMERIC(10,2),
  list_price_pen  NUMERIC(10,2),
  sku_agora       VARCHAR(30),
  sku_real_plaza  VARCHAR(30),
  sku_saga        VARCHAR(30),
  sku_ripley      VARCHAR(30),
  upc_real_plaza  VARCHAR(30),
  expiration_months INT,
  link            VARCHAR(1000),
  erp_system      erp.erp_system,
  company         VARCHAR(50),
  status          erp.sku_status DEFAULT 'Activo',
  registered_at   DATE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_sku_barcode ON erp.sku_master(barcode);
CREATE INDEX idx_sku_asin ON erp.sku_master(asin);
CREATE INDEX idx_sku_brand ON erp.sku_master(brand);
CREATE INDEX idx_sku_division ON erp.sku_master(division);

CREATE TABLE erp.pricing_rules (
  id              SERIAL PRIMARY KEY,
  sku             VARCHAR(20) NOT NULL REFERENCES erp.sku_master(sku),
  channel         erp.pricing_channel NOT NULL,
  cost_usd        NUMERIC(10,2),
  tax_usd         NUMERIC(10,2),
  shipping_usa_usd NUMERIC(10,2),
  import_cost_usd NUMERIC(10,2),
  peru_taxes      NUMERIC(10,2),
  delivery_peru_usd NUMERIC(10,2),
  total_cost_usd  NUMERIC(12,2),
  margin_pct      NUMERIC(5,2),
  base_price_no_igv NUMERIC(12,2),
  igv             NUMERIC(10,2),
  base_price_with_igv NUMERIC(12,2),
  final_price     NUMERIC(12,2),
  shipping_type   erp.transport_type,
  exchange_rate   NUMERIC(6,3),
  commission_pct  NUMERIC(5,2),
  status          VARCHAR(20) DEFAULT 'Activo',
  campaign        VARCHAR(100),
  revision_date   DATE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (sku, channel)
);

CREATE TABLE erp.mkp_commissions (
  id              SERIAL PRIMARY KEY,
  marketplace     VARCHAR(50) NOT NULL,
  category        VARCHAR(100),
  commission_pct  NUMERIC(5,2) NOT NULL,
  additional_fees NUMERIC(5,2) DEFAULT 0,
  notes           VARCHAR(200),
  effective_date  DATE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (marketplace, category, effective_date)
);

-- ============================================================
-- PHASE 4: TABLES — CORE
-- ============================================================

CREATE TABLE erp.clients (
  id              SERIAL PRIMARY KEY,
  document_type   erp.document_type NOT NULL DEFAULT 'DNI',
  document_number VARCHAR(20) NOT NULL,
  first_name      VARCHAR(100),
  last_name       VARCHAR(100),
  full_name       VARCHAR(200),
  email           VARCHAR(150),
  phone           VARCHAR(20),
  birth_date      DATE,
  acquisition_channel VARCHAR(100),
  referral_email  VARCHAR(150),
  purchase_frequency_days INT,
  last_purchase_days INT,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (document_type, document_number)
);

CREATE TABLE erp.addresses (
  id              SERIAL PRIMARY KEY,
  client_id       INT NOT NULL REFERENCES erp.clients(id),
  label           VARCHAR(50),
  department      VARCHAR(50),
  province        VARCHAR(50),
  district        VARCHAR(50),
  address         TEXT,
  street          VARCHAR(200),
  reference       TEXT,
  maps_link       VARCHAR(500),
  geo_lat         NUMERIC(10,7),
  geo_lng         NUMERIC(10,7),
  receiver_name   VARCHAR(200),
  receiver_dni    VARCHAR(20),
  receiver_phone  VARCHAR(20),
  special_instructions TEXT,
  shipping_id     VARCHAR(50),
  is_default      BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE erp.orders (
  id              SERIAL PRIMARY KEY,
  order_number    VARCHAR(20) GENERATED ALWAYS AS ('UP' || LPAD((id + 1000000)::TEXT, 7, '0')) STORED,
  client_id       INT REFERENCES erp.clients(id),
  address_id      INT REFERENCES erp.addresses(id),
  legal_entity_id INT REFERENCES erp.legal_entities(id),
  seller          VARCHAR(10),
  buyer           VARCHAR(10),
  sales_channel   VARCHAR(30),
  ad_channel      VARCHAR(50),
  campaign        VARCHAR(100),
  company         erp.company_brand,
  sale_type       erp.sale_type,
  business_name   VARCHAR(200),
  ruc             VARCHAR(20),
  total_sale_pen  NUMERIC(12,2),
  total_sale_usd  NUMERIC(12,2),
  shipping_cost   NUMERIC(10,2) DEFAULT 0,
  advance_payment NUMERIC(10,2) DEFAULT 0,
  remaining_payment NUMERIC(10,2) DEFAULT 0,
  payment_method  VARCHAR(50),
  payment_type    erp.payment_type,
  document_type   erp.invoice_doc_type DEFAULT 'Ticket',
  shopify_order   VARCHAR(50),
  mkp_order_number VARCHAR(50),
  quotation       VARCHAR(50),
  vip             BOOLEAN DEFAULT FALSE,
  order_status    erp.order_status DEFAULT 'Activa',
  cancellation_reason VARCHAR(200),
  order_time      VARCHAR(10),
  notes_commercial TEXT,
  notes_logistics TEXT,
  notes_admin     TEXT,
  notes_cancellation TEXT,
  post_sale_status VARCHAR(50),
  coupon          VARCHAR(50),
  influencer      VARCHAR(100),
  b2b_flag        VARCHAR(20),
  deals_flag      BOOLEAN DEFAULT FALSE,
  mkp_payment     NUMERIC(10,2),
  promised_business_days INT,
  deadline_date   DATE,
  new_deadline_date DATE,
  delivery_date   TIMESTAMPTZ,
  completed_at    TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_orders_number ON erp.orders(order_number);
CREATE INDEX idx_orders_channel ON erp.orders(sales_channel);
CREATE INDEX idx_orders_company ON erp.orders(company);
CREATE INDEX idx_orders_seller ON erp.orders(seller);
CREATE INDEX idx_orders_created ON erp.orders(created_at);
CREATE INDEX idx_orders_status ON erp.orders(order_status);
CREATE INDEX idx_orders_client ON erp.orders(client_id);

CREATE TABLE erp.order_items (
  id              SERIAL PRIMARY KEY,
  order_id        INT NOT NULL REFERENCES erp.orders(id),
  reference_code  VARCHAR(10),
  sku             VARCHAR(20),
  sku_mkp         VARCHAR(30),
  product_name    VARCHAR(500),
  description     TEXT,
  detail          VARCHAR(500),
  quantity        INT NOT NULL DEFAULT 1,
  -- Costos cotizados
  unit_cost_quoted_usd NUMERIC(10,2),
  total_cost_quoted_usd NUMERIC(12,2),
  taxes_usd       NUMERIC(10,2),
  shipping_usd    NUMERIC(10,2),
  unit_cost_total_usd NUMERIC(10,2),
  -- Precio de venta
  sale_price_pen  NUMERIC(12,2),
  sale_price_unit_pen NUMERIC(10,2),
  sale_price_no_igv NUMERIC(12,2),
  -- Costos reales
  product_cost_pen NUMERIC(12,2),
  import_cost_pen NUMERIC(12,2),
  other_costs_pen NUMERIC(12,2),
  cost_c2025_pen  NUMERIC(12,2),
  peru_taxes      NUMERIC(10,2),
  operational_costs NUMERIC(10,2),
  -- Margenes
  quoted_margin   NUMERIC(10,2),
  actual_margin_pen NUMERIC(12,2),
  actual_margin_pct NUMERIC(5,2),
  expected_margin NUMERIC(10,2),
  exchange_rate   NUMERIC(6,3),
  -- Producto
  product_link    VARCHAR(1000),
  purchase_type   erp.purchase_item_type DEFAULT 'Internacional',
  transport_type  erp.transport_type,
  shipping_type   VARCHAR(50),
  weight_kg       NUMERIC(8,2),
  division        erp.division_type,
  category_1      VARCHAR(100),
  category_2      VARCHAR(100),
  category_3      VARCHAR(100),
  category_4      VARCHAR(100),
  brand           VARCHAR(100),
  product_condition erp.product_condition DEFAULT 'Nuevo',
  barcode         VARCHAR(50),
  asin            VARCHAR(20),
  product_allowed erp.product_restriction,
  serial_number   VARCHAR(100),
  -- Estado
  status          erp.item_status DEFAULT 'Pendiente Compra',
  -- Control
  cancelled       BOOLEAN DEFAULT FALSE,
  cancellation_reason erp.cancellation_reason,
  priority_purchase BOOLEAN DEFAULT FALSE,
  customer_deadline DATE,
  warehouse_days  INT,
  tracking_code   VARCHAR(50),
  store_name      VARCHAR(100),
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_items_reference ON erp.order_items(reference_code);
CREATE INDEX idx_items_sku ON erp.order_items(sku);
CREATE INDEX idx_items_status ON erp.order_items(status);
CREATE INDEX idx_items_order ON erp.order_items(order_id);
CREATE INDEX idx_items_order_status ON erp.order_items(order_id, status);
CREATE INDEX idx_items_division ON erp.order_items(division);
CREATE INDEX idx_items_brand ON erp.order_items(brand);

-- Shipments (before purchases/trackings since they reference it)
CREATE TABLE erp.shipments (
  id              SERIAL PRIMARY KEY,
  transport_document VARCHAR(30) UNIQUE,
  courier         VARCHAR(30),
  invoice_to      VARCHAR(200),
  consignee       VARCHAR(200),
  etd             DATE,
  eta             DATE,
  flight_date     DATE,
  arrival_date    DATE,
  instruction_date DATE,
  estimated_office_arrival DATE,
  gross_weight    NUMERIC(10,2),
  total_cases     INT,
  canal           erp.customs_channel DEFAULT 'Verde',
  freight         NUMERIC(10,2),
  inspection      NUMERIC(10,2),
  gop             NUMERIC(10,2),
  delivery_cost   NUMERIC(10,2),
  total_cost      NUMERIC(12,2),
  total_guide_cost NUMERIC(12,2),
  commission_per_product NUMERIC(10,2),
  weight_global   NUMERIC(8,2),
  weight_aztra    NUMERIC(8,2),
  weight_unaluka_com NUMERIC(8,2),
  shipment_status erp.shipment_status DEFAULT 'Preparando',
  approval_head   VARCHAR(50),
  payment_status  erp.payment_status DEFAULT 'Pendiente',
  payment_date    DATE,
  payment_receipt VARCHAR(200),
  receipt_sent    BOOLEAN DEFAULT FALSE,
  company         VARCHAR(50),
  notes_logistics TEXT,
  lead_time       INT,
  month_embarque  VARCHAR(20),
  external_worker VARCHAR(100),
  tax_adjustment  NUMERIC(10,2),
  registered      BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_shipments_doc ON erp.shipments(transport_document);
CREATE INDEX idx_shipments_status ON erp.shipments(shipment_status);

-- WHR
CREATE TABLE erp.warehouse_receipts (
  id              SERIAL PRIMARY KEY,
  whr_code        VARCHAR(20) NOT NULL UNIQUE,
  storage         VARCHAR(50),
  status          erp.whr_status DEFAULT 'Pending',
  whr_date        DATE,
  tracking_number VARCHAR(100),
  house_number    VARCHAR(50),
  customs_reference VARCHAR(50),
  consignee       VARCHAR(200),
  reference       VARCHAR(200),
  shipper         VARCHAR(200),
  total_cases     INT,
  weight_kg       NUMERIC(10,2),
  volume          NUMERIC(10,2),
  po_number       VARCHAR(50),
  so_number       VARCHAR(50),
  fob_value       NUMERIC(12,2),
  difference      NUMERIC(10,2),
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_whr_code ON erp.warehouse_receipts(whr_code);
CREATE INDEX idx_whr_tracking ON erp.warehouse_receipts(tracking_number);

-- Purchases
CREATE TABLE erp.purchases (
  id              SERIAL PRIMARY KEY,
  item_id         INT NOT NULL REFERENCES erp.order_items(id),
  invoice_number  VARCHAR(50),
  purchase_link   VARCHAR(1000),
  store           VARCHAR(100),
  supplier        VARCHAR(200),
  email_account   VARCHAR(100),
  credit_card     VARCHAR(10),
  country         VARCHAR(10) DEFAULT 'USA',
  buyer           VARCHAR(10),
  quantity_purchased INT NOT NULL,
  unit_cost_usd   NUMERIC(10,2),
  subtotal_usd    NUMERIC(10,2),
  taxes_usd       NUMERIC(10,2) DEFAULT 0,
  shipping_usd    NUMERIC(10,2) DEFAULT 0,
  extra_costs_usd NUMERIC(10,2) DEFAULT 0,
  discount_usd    NUMERIC(10,2) DEFAULT 0,
  total_cost_usd  NUMERIC(12,2),
  exchange_rate   NUMERIC(6,3),
  product_cost_pen NUMERIC(12,2),
  additional_lima_pen NUMERIC(10,2),
  import_cost_usd NUMERIC(10,2),
  total_import_pen NUMERIC(12,2),
  total_with_commission_pen NUMERIC(12,2),
  purchase_status erp.purchase_status DEFAULT 'Pendiente Compra',
  reception_type  erp.reception_type DEFAULT 'Courier Extranjero',
  tracking_number VARCHAR(100),
  tracking_invoice VARCHAR(100),
  courier_usa     VARCHAR(50),
  shipping_address VARCHAR(200),
  shipping_city   VARCHAR(50),
  shipping_state  VARCHAR(10),
  shipping_zip    VARCHAR(20),
  on_hold         BOOLEAN DEFAULT FALSE,
  on_hold_reason  erp.on_hold_reason,
  on_hold_duration_hr NUMERIC(5,2),
  on_hold_reviews INT DEFAULT 0,
  on_hold_history TEXT,
  overcost_amount NUMERIC(10,2),
  overcost_reason VARCHAR(200),
  message_to_sales TEXT,
  incident_type   VARCHAR(50),
  incident_followup erp.incident_followup,
  resolution_time_hrs NUMERIC(8,2),
  kpi_tracking    INT,
  kpi_fulfillment VARCHAR(20),
  savings_usd     NUMERIC(10,2),
  purchase_week   VARCHAR(10),
  purchase_year   INT,
  purchased_at    TIMESTAMPTZ,
  confirmed_at    TIMESTAMPTZ,
  warehouse_foreign_at TIMESTAMPTZ,
  repurchase_at   TIMESTAMPTZ,
  purchase_deadline TIMESTAMPTZ,
  estimated_arrival_usa DATE,
  guide           VARCHAR(50),
  repurchase_code VARCHAR(10),
  repurchase_approved BOOLEAN DEFAULT FALSE,
  cancelled       BOOLEAN DEFAULT FALSE,
  recap_date      DATE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_purchases_item ON erp.purchases(item_id);
CREATE INDEX idx_purchases_invoice ON erp.purchases(invoice_number);
CREATE INDEX idx_purchases_tracking ON erp.purchases(tracking_number);
CREATE INDEX idx_purchases_status ON erp.purchases(purchase_status);
CREATE INDEX idx_purchases_buyer ON erp.purchases(buyer);
CREATE INDEX idx_purchases_store ON erp.purchases(store);

-- Trackings
CREATE TABLE erp.trackings (
  id              SERIAL PRIMARY KEY,
  tracking_code   VARCHAR(20) GENERATED ALWAYS AS ('IMP' || LPAD((id + 1000000)::TEXT, 7, '0')) STORED,
  purchase_id     INT NOT NULL REFERENCES erp.purchases(id),
  shipment_id     INT REFERENCES erp.shipments(id),
  whr_id          INT REFERENCES erp.warehouse_receipts(id),
  tracking_number VARCHAR(100),
  tracking_invoice VARCHAR(100),
  tracking_bot    VARCHAR(100),
  carrier         VARCHAR(50),
  tracking_status erp.tracking_status DEFAULT 'Pendiente',
  coincidence_usa BOOLEAN DEFAULT FALSE,
  warehouse_code  VARCHAR(20),
  barcode_received VARCHAR(50),
  quantity        INT,
  product_breakdown VARCHAR(500),
  serial_number   VARCHAR(100),
  brand           VARCHAR(100),
  weight_kg       NUMERIC(8,2),
  volume          VARCHAR(20),
  embarque_group  INT,
  embarque_quantity INT,
  embarque_cost   NUMERIC(10,2),
  alexim_tracking VARCHAR(50),
  alexim_register_date DATE,
  alexim_validation_date DATE,
  traveler_name   VARCHAR(100),
  scheduled_trip_date DATE,
  traveler_cost   NUMERIC(10,2),
  subtotal_usd    NUMERIC(10,2),
  taxes_usd       NUMERIC(10,2),
  shipping_cost_usd NUMERIC(10,2),
  extra_costs_usd NUMERIC(10,2),
  discount_usd    NUMERIC(10,2),
  total_usd       NUMERIC(12,2),
  total_pen       NUMERIC(12,2),
  exchange_rate   NUMERIC(6,3),
  import_cost_usd NUMERIC(10,2),
  additional_lima_pen NUMERIC(10,2),
  total_import_pen NUMERIC(12,2),
  classification  erp.customs_classification,
  consignee_code  VARCHAR(20),
  consignee_name  VARCHAR(200),
  consignee_dni   VARCHAR(20),
  consignee_reference VARCHAR(200),
  customs_document VARCHAR(50),
  translation     TEXT,
  model_article   VARCHAR(200),
  translated_article TEXT,
  homologation_code VARCHAR(50),
  item_alexim     INT,
  guide           VARCHAR(50),
  consolidated_code VARCHAR(50),
  incident_type   erp.tracking_incident_type,
  incident_status erp.incident_followup,
  incident_start_date TIMESTAMPTZ,
  purchase_date   DATE,
  estimated_arrival_usa DATE,
  warehouse_usa_validated DATE,
  shipment_date   DATE,
  arrival_date    DATE,
  warehouse_national_date DATE,
  customs_red_channel_date DATE,
  dispatch_date   DATE,
  delivery_date   DATE,
  detention_date  TIMESTAMPTZ,
  odoo_uploaded_date TIMESTAMPTZ,
  kpi_seguimiento INT,
  kpi_embarque    INT,
  kpi_embarque_llegada INT,
  kpi_almacen     INT,
  kpi_picking     INT,
  cancelled       BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_trackings_number ON erp.trackings(tracking_number);
CREATE INDEX idx_trackings_purchase ON erp.trackings(purchase_id);
CREATE INDEX idx_trackings_shipment ON erp.trackings(shipment_id);
CREATE INDEX idx_trackings_status ON erp.trackings(tracking_status);

-- Dispatches
CREATE TABLE erp.dispatches (
  id              SERIAL PRIMARY KEY,
  dispatch_code   VARCHAR(20) UNIQUE,
  order_id        INT NOT NULL REFERENCES erp.orders(id),
  address_id      INT REFERENCES erp.addresses(id),
  dispatch_status erp.dispatch_status DEFAULT 'Listo para Entrega',
  incident_type   erp.dispatch_incident,
  courier         erp.courier_type,
  courier_tracking VARCHAR(50),
  courier_ticket  VARCHAR(50),
  courier_comment TEXT,
  shipping_value  NUMERIC(10,2),
  weight_kg       INT DEFAULT 1,
  maps_link       VARCHAR(500),
  delivery_type   VARCHAR(50),
  packaging_type  VARCHAR(20),
  label_generated BOOLEAN DEFAULT FALSE,
  olva_cost       NUMERIC(10,2),
  olva_invoice    VARCHAR(50),
  olva_order_service VARCHAR(50),
  photo_before_url VARCHAR(500),
  photo_delivery_url VARCHAR(500),
  culmination_validated BOOLEAN DEFAULT FALSE,
  receiving_person VARCHAR(200),
  review_sent     BOOLEAN DEFAULT FALSE,
  review_status   VARCHAR(50),
  review_sent_at  TIMESTAMPTZ,
  dispatch_date   TIMESTAMPTZ,
  picking_date    TIMESTAMPTZ,
  in_route_date   TIMESTAMPTZ,
  completed_date  TIMESTAMPTZ,
  customer_delivery_date DATE,
  delivery_deadline DATE,
  incident_date   TIMESTAMPTZ,
  inverse_logistics_date TIMESTAMPTZ,
  correlativo     VARCHAR(20),
  month           VARCHAR(20),
  company         VARCHAR(50),
  sales_channel   VARCHAR(30),
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_dispatches_order ON erp.dispatches(order_id);
CREATE INDEX idx_dispatches_status ON erp.dispatches(dispatch_status);
CREATE INDEX idx_dispatches_courier ON erp.dispatches(courier);

CREATE TABLE erp.dispatch_items (
  id              SERIAL PRIMARY KEY,
  dispatch_id     INT NOT NULL REFERENCES erp.dispatches(id),
  item_id         INT NOT NULL REFERENCES erp.order_items(id),
  quantity_dispatched INT NOT NULL,
  serial_number   VARCHAR(100),
  sku             VARCHAR(20),
  product_name    VARCHAR(500),
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_dispatch_items_dispatch ON erp.dispatch_items(dispatch_id);
CREATE INDEX idx_dispatch_items_item ON erp.dispatch_items(item_id);

-- ============================================================
-- PHASE 5: TABLES — FINANCIERO
-- ============================================================

CREATE TABLE erp.payments (
  id              SERIAL PRIMARY KEY,
  order_id        INT NOT NULL REFERENCES erp.orders(id),
  payment_date    TIMESTAMPTZ,
  amount          NUMERIC(12,2) NOT NULL,
  currency        erp.currency_type DEFAULT 'PEN',
  method          VARCHAR(50),
  bank            VARCHAR(50),
  operation_code  VARCHAR(50),
  payment_type    VARCHAR(30),
  deposit_type    VARCHAR(20),
  status          erp.payment_status DEFAULT 'Pendiente',
  exchange_rate   NUMERIC(6,3),
  receipt_url     VARCHAR(500),
  client_receipt_url VARCHAR(500),
  verified        BOOLEAN DEFAULT FALSE,
  commercial_name VARCHAR(200),
  journal         VARCHAR(50),
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_payments_order ON erp.payments(order_id);
CREATE INDEX idx_payments_status ON erp.payments(status);

CREATE TABLE erp.invoices (
  id              SERIAL PRIMARY KEY,
  order_id        INT REFERENCES erp.orders(id),
  legal_entity_id INT NOT NULL REFERENCES erp.legal_entities(id),
  document_code   VARCHAR(100),
  document_type   VARCHAR(50),
  document_number VARCHAR(30),
  document_date   DATE,
  company         VARCHAR(50),
  product_service VARCHAR(500),
  purchase_type   VARCHAR(20),
  total_cost      NUMERIC(12,2),
  product_cost    NUMERIC(12,2),
  courier_cost    NUMERIC(12,2),
  traveler_cost   NUMERIC(12,2),
  other_expenses  NUMERIC(12,2),
  gross_cost      NUMERIC(12,2),
  tax_base        NUMERIC(12,2),
  product_price   NUMERIC(12,2),
  import_revenue  NUMERIC(12,2),
  gross_revenue   NUMERIC(12,2),
  sale_status     VARCHAR(50),
  gross_margin_pen NUMERIC(12,2),
  gross_margin_pct NUMERIC(5,2),
  gross_margin_category VARCHAR(50),
  commission_pct  NUMERIC(5,2),
  commission_value NUMERIC(12,2),
  net_revenue     NUMERIC(12,2),
  net_cost        NUMERIC(12,2),
  net_margin_pen  NUMERIC(12,2),
  net_margin_pct  NUMERIC(5,2),
  sales_expense   NUMERIC(12,2),
  quantity        INT,
  client_name     VARCHAR(200),
  client_document VARCHAR(20),
  client_email    VARCHAR(150),
  client_phone    VARCHAR(20),
  district        VARCHAR(50),
  city            VARCHAR(50),
  ad_channel      VARCHAR(100),
  sales_channel   VARCHAR(50),
  generic_channel VARCHAR(50),
  channel_code    VARCHAR(30),
  sku             VARCHAR(20),
  barcode_code    VARCHAR(50),
  product_type_flag VARCHAR(20),
  ticket_class    VARCHAR(30),
  ticket_range    VARCHAR(30),
  seller          VARCHAR(50),
  payment_status  erp.invoice_payment_status,
  delivery_status VARCHAR(50),
  purchase_order  VARCHAR(50),
  reversed        BOOLEAN DEFAULT FALSE,
  error_status    VARCHAR(200),
  error_responsible VARCHAR(100),
  month           VARCHAR(20),
  month_number    INT,
  quarter         VARCHAR(10),
  year            INT,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_invoices_document ON erp.invoices(document_number);
CREATE INDEX idx_invoices_order ON erp.invoices(order_id);

CREATE TABLE erp.cashflow_entries (
  id              SERIAL PRIMARY KEY,
  legal_entity_id INT NOT NULL REFERENCES erp.legal_entities(id),
  account_name    VARCHAR(50),
  month           VARCHAR(20),
  entry_date      DATE NOT NULL,
  concept         VARCHAR(500),
  amount_pen      NUMERIC(12,2),
  amount_usd      NUMERIC(12,2),
  real_amount     NUMERIC(12,2),
  branch_code     VARCHAR(20),
  operation_number VARCHAR(50),
  company         VARCHAR(50),
  movement_type   erp.cashflow_direction NOT NULL,
  cashflow_group  VARCHAR(100),
  subgroup_1      VARCHAR(100),
  subgroup_2      VARCHAR(100),
  expense_type    erp.expense_type,
  receipt         VARCHAR(200),
  justification   TEXT,
  comment         TEXT,
  report_month    VARCHAR(20),
  year            INT,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_cashflow_date ON erp.cashflow_entries(entry_date);
CREATE INDEX idx_cashflow_entity ON erp.cashflow_entries(legal_entity_id);

CREATE TABLE erp.bank_reconciliations (
  id              SERIAL PRIMARY KEY,
  legal_entity_id INT NOT NULL REFERENCES erp.legal_entities(id),
  bank_account    VARCHAR(50) NOT NULL,
  bank_name       VARCHAR(30),
  currency        erp.currency_type NOT NULL,
  month           VARCHAR(20),
  entry_date      DATE NOT NULL,
  concept         VARCHAR(500),
  amount          NUMERIC(12,2),
  balance         NUMERIC(12,2),
  branch_code     VARCHAR(20),
  operation_number VARCHAR(50),
  movement_number VARCHAR(20),
  company         VARCHAR(50),
  movement_type   erp.cashflow_direction NOT NULL,
  receipt         VARCHAR(200),
  justification   TEXT,
  justification_link VARCHAR(500),
  cashflow_group  VARCHAR(100),
  subgroup_1      VARCHAR(100),
  subgroup_2      VARCHAR(100),
  ticket_comprobante VARCHAR(50),
  reconciled      BOOLEAN DEFAULT FALSE,
  report_month    VARCHAR(20),
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_recon_account ON erp.bank_reconciliations(bank_account);
CREATE INDEX idx_recon_date ON erp.bank_reconciliations(entry_date);

CREATE TABLE erp.credit_card_transactions (
  id              SERIAL PRIMARY KEY,
  card_last_four  VARCHAR(10) NOT NULL,
  card_holder     VARCHAR(100),
  bank            VARCHAR(30),
  card_type       VARCHAR(50),
  country         erp.country_code NOT NULL,
  month           VARCHAR(20),
  entry_date      DATE NOT NULL,
  concept         VARCHAR(500),
  amount_usd      NUMERIC(12,2),
  amount_pen      NUMERIC(12,2),
  company         VARCHAR(50),
  movement_type   erp.cc_movement_type,
  justification   VARCHAR(500),
  recognized      BOOLEAN DEFAULT TRUE,
  report_month    VARCHAR(20),
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_cc_card ON erp.credit_card_transactions(card_last_four);
CREATE INDEX idx_cc_date ON erp.credit_card_transactions(entry_date);

CREATE TABLE erp.courier_settlements (
  id              SERIAL PRIMARY KEY,
  shipment_id     INT REFERENCES erp.shipments(id),
  courier         VARCHAR(30) NOT NULL,
  transport_document VARCHAR(30),
  consignee       VARCHAR(200),
  flight_date     DATE,
  etd             DATE,
  eta             DATE,
  gross_weight    NUMERIC(10,2),
  cases           INT,
  freight         NUMERIC(10,2),
  inspection      NUMERIC(10,2),
  gop             NUMERIC(10,2),
  delivery_cost   NUMERIC(10,2),
  category        VARCHAR(50),
  total           NUMERIC(12,2),
  total_guide     NUMERIC(12,2),
  delivery_address VARCHAR(200),
  delivery_district VARCHAR(50),
  weight_global   NUMERIC(8,2),
  weight_aztra    NUMERIC(8,2),
  weight_unaluka_com NUMERIC(8,2),
  cost_global_usd NUMERIC(10,2),
  cost_aztra_usd  NUMERIC(10,2),
  cost_unaluka_com_usd NUMERIC(10,2),
  approval_head   VARCHAR(50),
  payment_status  erp.payment_status DEFAULT 'Pendiente',
  payment_date    DATE,
  payment_receipt VARCHAR(200),
  receipt_sent    BOOLEAN DEFAULT FALSE,
  company         VARCHAR(50),
  notes           TEXT,
  lead_time       INT,
  month_embarque  VARCHAR(20),
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_settlements_doc ON erp.courier_settlements(transport_document);
CREATE INDEX idx_settlements_courier ON erp.courier_settlements(courier);

CREATE TABLE erp.customs_holds (
  id              SERIAL PRIMARY KEY,
  shipment_id     INT REFERENCES erp.shipments(id),
  order_id        INT REFERENCES erp.orders(id),
  reference_code  VARCHAR(10),
  courier         VARCHAR(30),
  canal           VARCHAR(10) DEFAULT 'Rojo',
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
  concept         VARCHAR(200),
  amount_usd      NUMERIC(10,2),
  exchange_rate   NUMERIC(6,3),
  amount_pen      NUMERIC(10,2),
  payment_status  erp.payment_status DEFAULT 'Pendiente',
  payment_date    DATE,
  payment_receipt VARCHAR(200),
  receipt_sent    BOOLEAN DEFAULT FALSE,
  approval_head   VARCHAR(50),
  reason          TEXT,
  liquidation     VARCHAR(50),
  dam             VARCHAR(50),
  guide           VARCHAR(50),
  shipment_date   DATE,
  month           VARCHAR(20),
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- PHASE 6: TABLES — LOGISTICA
-- ============================================================

CREATE TABLE erp.consignees (
  id              SERIAL PRIMARY KEY,
  dni             VARCHAR(20) NOT NULL UNIQUE,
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
  company         VARCHAR(50),
  notes           TEXT,
  registered_at   DATE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_consignees_ruc ON erp.consignees(ruc);

CREATE TABLE erp.traveler_payments (
  id              SERIAL PRIMARY KEY,
  payment_code    VARCHAR(20) UNIQUE,
  order_id        INT REFERENCES erp.orders(id),
  reference_code  VARCHAR(10),
  traveler_name   VARCHAR(200),
  traveler_dni    VARCHAR(20),
  route           VARCHAR(100),
  service_type    VARCHAR(200),
  requested_by    VARCHAR(100),
  month           VARCHAR(20),
  amount          NUMERIC(10,2),
  currency        erp.currency_type,
  payment_method  VARCHAR(50),
  bank            VARCHAR(50),
  account_number  VARCHAR(50),
  cci             VARCHAR(50),
  authorized_by   VARCHAR(100),
  payment_status  erp.payment_status DEFAULT 'Pendiente',
  amount_paid     NUMERIC(10,2),
  payment_date    DATE,
  receipt_url     VARCHAR(500),
  exchange_rate   NUMERIC(6,3),
  notes           TEXT,
  invoice_number  VARCHAR(50),
  product_description TEXT,
  destination     VARCHAR(100),
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- PHASE 7: TABLES — OPERACIONES
-- ============================================================

CREATE TABLE erp.incidents (
  id              SERIAL PRIMARY KEY,
  order_id        INT REFERENCES erp.orders(id),
  item_id         INT REFERENCES erp.order_items(id),
  reference_code  VARCHAR(10),
  incident_date   DATE,
  purchase_date   DATE,
  company         VARCHAR(50),
  sales_channel   VARCHAR(30),
  generic_channel VARCHAR(50),
  order_number    VARCHAR(50),
  incident_group  erp.incident_group,
  incident_type   VARCHAR(100),
  incident_value_usd NUMERIC(10,2),
  product_value_usd NUMERIC(10,2),
  incident_value_pen NUMERIC(12,2),
  product_value_pen NUMERIC(12,2),
  exchange_rate   NUMERIC(6,3),
  operational_cost NUMERIC(10,2),
  product_name    VARCHAR(500),
  sku             VARCHAR(20),
  store           VARCHAR(100),
  status          erp.incident_status DEFAULT 'En proceso',
  responsible     VARCHAR(100),
  notes           TEXT,
  notes_logistics TEXT,
  notes_admin     TEXT,
  invoice         VARCHAR(50),
  link            VARCHAR(1000),
  quantity        INT,
  courier_name    VARCHAR(50),
  problem_description TEXT,
  penalty_reason  VARCHAR(200),
  penalty_amount  NUMERIC(10,2),
  liquidation_month VARCHAR(20),
  client_dni      VARCHAR(20),
  client_name     VARCHAR(200),
  pickup_type     VARCHAR(50),
  month           VARCHAR(20),
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_incidents_order ON erp.incidents(order_id);
CREATE INDEX idx_incidents_type ON erp.incidents(incident_group, incident_type);
CREATE INDEX idx_incidents_status ON erp.incidents(status);

CREATE TABLE erp.reviews (
  id              SERIAL PRIMARY KEY,
  dispatch_id     INT NOT NULL REFERENCES erp.dispatches(id),
  dispatch_code   VARCHAR(20),
  review_sent     BOOLEAN DEFAULT FALSE,
  review_sent_at  TIMESTAMPTZ,
  review_status   VARCHAR(50),
  bot_execution_at TIMESTAMPTZ,
  order_codes     JSONB,
  reference_codes JSONB,
  skus            JSONB,
  products        JSONB,
  client_name     VARCHAR(200),
  client_document VARCHAR(20),
  client_phone    VARCHAR(20),
  company         VARCHAR(50),
  department      VARCHAR(50),
  delivery_type   VARCHAR(50),
  delivery_date   DATE,
  deadline_date   DATE,
  delivered_on_time BOOLEAN,
  courier_name    VARCHAR(50),
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE erp.inventory_counts (
  id              SERIAL PRIMARY KEY,
  sku             VARCHAR(20) NOT NULL,
  count_date      DATE NOT NULL,
  stock_odoo      INT,
  stock_physical  INT,
  stock_difference INT,
  daily_sales_qty NUMERIC(5,2),
  weekly_sales_qty NUMERIC(5,2),
  weekly_sales_pct NUMERIC(5,2),
  replenishment_needed INT,
  recommendation  TEXT,
  entry_type      VARCHAR(20),
  company         VARCHAR(50),
  category        VARCHAR(100),
  cost_total_pen  NUMERIC(12,2),
  cost_approx_pen NUMERIC(10,2),
  warehouse_days  INT,
  product_status  VARCHAR(50),
  product_name    VARCHAR(500),
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (sku, count_date)
);

CREATE INDEX idx_inventory_date ON erp.inventory_counts(count_date);

-- ============================================================
-- PHASE 8: TABLES — COMERCIAL
-- ============================================================

CREATE TABLE erp.sales_targets (
  id              SERIAL PRIMARY KEY,
  year            INT NOT NULL,
  month           INT NOT NULL,
  seller          VARCHAR(50) NOT NULL,
  company         VARCHAR(50),
  channel         VARCHAR(50),
  division        erp.division_type,
  target_revenue_pen NUMERIC(12,2),
  target_units    INT,
  actual_revenue_pen NUMERIC(12,2),
  actual_units    INT,
  achievement_pct NUMERIC(5,2),
  commission_tier VARCHAR(20),
  commission_pct  NUMERIC(5,2),
  commission_pen  NUMERIC(10,2),
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (year, month, seller, company, channel, division)
);

-- ============================================================
-- PHASE 9: TABLES — RRHH
-- ============================================================

CREATE TABLE erp.attendance_logs (
  id              SERIAL PRIMARY KEY,
  employee_id     INT NOT NULL REFERENCES erp.employees(id),
  log_date        DATE NOT NULL,
  clock_in        TIMESTAMPTZ,
  clock_out       TIMESTAMPTZ,
  device_in       VARCHAR(50),
  device_out      VARCHAR(50),
  hours_worked    NUMERIC(5,2),
  is_late         BOOLEAN DEFAULT FALSE,
  late_minutes    INT DEFAULT 0,
  deduction       NUMERIC(10,2) DEFAULT 0,
  notes           TEXT,
  year            INT,
  month           INT,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (employee_id, log_date)
);

CREATE INDEX idx_attendance_date ON erp.attendance_logs(log_date);

-- ============================================================
-- PHASE 10: TABLES — SISTEMA
-- ============================================================

CREATE TABLE erp.audit_log (
  id              BIGSERIAL PRIMARY KEY,
  entity_type     VARCHAR(50) NOT NULL,
  entity_id       INT NOT NULL,
  field_changed   VARCHAR(100),
  old_value       TEXT,
  new_value       TEXT,
  changed_by      VARCHAR(50),
  change_reason   VARCHAR(200),
  state_timestamp TIMESTAMPTZ,
  transition_days INT,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_audit_entity ON erp.audit_log(entity_type, entity_id);
CREATE INDEX idx_audit_date ON erp.audit_log(created_at);

CREATE TABLE erp.payment_requests (
  id              SERIAL PRIMARY KEY,
  request_code    VARCHAR(20) UNIQUE,
  request_type    erp.request_type NOT NULL,
  requested_by    VARCHAR(200),
  approved_by     VARCHAR(100),
  concept         TEXT,
  amount          NUMERIC(12,2),
  currency        erp.currency_type DEFAULT 'PEN',
  payment_method  VARCHAR(50),
  bank_account    VARCHAR(50),
  account_holder  VARCHAR(200),
  company         VARCHAR(50),
  order_number    VARCHAR(200),
  reference_code  VARCHAR(10),
  client_name     VARCHAR(200),
  client_dni      VARCHAR(20),
  status          erp.payment_status DEFAULT 'Pendiente',
  payment_date    DATE,
  receipt_url     VARCHAR(500),
  max_payment_date DATE,
  exchange_rate   NUMERIC(6,3),
  original_deposit_date DATE,
  original_bank   VARCHAR(50),
  refund_reason   TEXT,
  refund_deadline VARCHAR(20),
  expense_date    DATE,
  boleta_factura  VARCHAR(100),
  receipt_upload_url VARCHAR(500),
  notes           TEXT,
  order_seq       INT,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_requests_type ON erp.payment_requests(request_type);
CREATE INDEX idx_requests_status ON erp.payment_requests(status);

-- Stock Requests
CREATE TABLE erp.stock_requests (
  id              SERIAL PRIMARY KEY,
  request_code    VARCHAR(20) NOT NULL,  -- AR00001
  sku             VARCHAR(20),
  category        VARCHAR(100),
  product_name    VARCHAR(500),
  brand           VARCHAR(100),
  purchase_link   VARCHAR(1000),
  request_date    DATE,
  max_purchase_date DATE,
  max_arrival_date DATE,
  quantity_required INT,
  quantity_purchased INT DEFAULT 0,
  quantity_pending INT,
  unit_cost_usd   NUMERIC(10,2),
  final_unit_cost_usd NUMERIC(10,2),
  budget          NUMERIC(12,2),
  payment_method  VARCHAR(50),
  status          VARCHAR(100),
  notes           TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_stock_req_code ON erp.stock_requests(request_code);

-- ============================================================
-- PHASE 11: MASTER VIEW
-- ============================================================

CREATE OR REPLACE VIEW erp.v_master_operations AS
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

FROM erp.order_items oi
  JOIN erp.orders o ON oi.order_id = o.id
  LEFT JOIN erp.purchases p ON p.item_id = oi.id
  LEFT JOIN erp.trackings t ON t.purchase_id = p.id
  LEFT JOIN erp.shipments s ON t.shipment_id = s.id
  LEFT JOIN erp.dispatch_items di ON di.item_id = oi.id
  LEFT JOIN erp.dispatches d ON di.dispatch_id = d.id
  LEFT JOIN erp.clients c ON o.client_id = c.id
  LEFT JOIN erp.addresses a ON o.address_id = a.id;

-- ============================================================
-- PHASE 12: SEED DATA
-- ============================================================

-- Legal entities
INSERT INTO erp.legal_entities (name, ruc, brand, country) VALUES
  ('LUKEAR SAC', NULL, 'Unaluka Global', 'PE'),
  ('SALTALTO SAC', NULL, 'Aztra', 'PE'),
  ('OLIND SAC', NULL, 'Unaluka.com', 'PE'),
  ('BENGA SAC', NULL, 'Grupo Unaluka', 'PE');

-- Sales channels (top 20 from analysis)
INSERT INTO erp.sales_channels (channel_code, channel_name, generic_group, company, channel_type) VALUES
  ('AG-UL-IN', 'Agora Unaluka Internacional', 'Unaluka.com MKP Internacional', 'Unaluka.com', 'MKP'),
  ('AG-AZ-ST', 'Agora Aztra Stock', 'Aztra MKP Stock', 'Aztra', 'MKP'),
  ('WSP-UL-GL', 'WhatsApp Unaluka Global', 'Unaluka Global Directo', 'Unaluka Global', 'Directo'),
  ('WEB-UL-IN', 'Web Unaluka Internacional', 'Unaluka.com Web', 'Unaluka.com', 'Web'),
  ('WEB-AZ-ST', 'Web Aztra Stock', 'Aztra Web Stock', 'Aztra', 'Web'),
  ('WEB-AZ-IN', 'Web Aztra Internacional', 'Aztra Web Internacional', 'Aztra', 'Web'),
  ('RIP-UL-IN', 'Ripley Unaluka Internacional', 'Unaluka.com MKP Internacional', 'Unaluka.com', 'MKP'),
  ('RIP-AZ-ST', 'Ripley Aztra Stock', 'Aztra MKP Stock', 'Aztra', 'MKP'),
  ('FAB-AZ-ST', 'Falabella Aztra Stock', 'Aztra MKP Stock', 'Aztra', 'MKP'),
  ('FAB-AZ-IN', 'Falabella Aztra Internacional', 'Aztra MKP Internacional', 'Aztra', 'MKP'),
  ('ML-UL-ST', 'MercadoLibre Unaluka Stock', 'Unaluka.com MKP Stock', 'Unaluka.com', 'MKP'),
  ('RAP-AZ-ST', 'Rappi Aztra Stock', 'Aztra MKP Stock', 'Aztra', 'MKP'),
  ('IN-AZ-IN', 'Instagram Aztra Internacional', 'Aztra Directo', 'Aztra', 'Directo'),
  ('WSP-AZ-GL', 'WhatsApp Aztra Global', 'Aztra Directo', 'Aztra', 'Directo'),
  ('MKT-UL-IN', 'Marketplace Unaluka Internacional', 'Unaluka.com MKP Internacional', 'Unaluka.com', 'MKP'),
  ('B2B-UL-GL', 'B2B Unaluka Global', 'B2B', 'Unaluka Global', 'B2B'),
  ('YAP-AZ-ST', 'Yape Aztra Stock', 'Aztra MKP Stock', 'Aztra', 'MKP'),
  ('WEB-UL-GL', 'Web Unaluka Global', 'Unaluka Global Web', 'Unaluka Global', 'Web'),
  ('AG-UL-ST', 'Agora Unaluka Stock', 'Unaluka.com MKP Stock', 'Unaluka.com', 'MKP'),
  ('WSP-UL-IN', 'WhatsApp Unaluka Internacional', 'Unaluka.com Directo', 'Unaluka.com', 'Directo');

-- Done
SELECT 'Schema created successfully' AS status;
