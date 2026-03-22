# ERP BackInstinc — Project Roadmap

**Proyecto:** erp-backinstinc (Unaluka Group ERP)
**Fecha:** 2026-03-21
**Versión:** 1.1 (corregido: state machine, sin NocoDB, Odoo solo SUNAT)
**Autores:** Claude (Arquitectura) + Codex GPT-5.4 (PM) + Equipo Unaluka
**Estado:** Planificación

---

## 1. RESUMEN EJECUTIVO

### Qué es este proyecto
Un backend ERP completo construido desde cero que reemplaza la operación actual (Excel + herramientas dispersas) por una API profesional con base de datos normalizada PostgreSQL.

### Por qué lo construimos
- La operación actual depende de hojas de cálculo (342 hojas, 212 MB) sin validación de datos
- No existen reglas de negocio automatizadas ni transiciones de estado controladas
- Los errores operacionales (items stuck, órdenes duplicadas, datos inconsistentes) son causados por la falta de un backend robusto
- **Este ERP es la fuente de verdad**: reemplaza completamente cualquier herramienta anterior (NocoDB queda descontinuado, Odoo se usa SOLO para facturación electrónica SUNAT)

### Qué hace el backend (explicado simple)

```
FRONTEND (lo que ven los usuarios)     BACKEND (el cerebro)           DATABASE (la memoria)
   ┌───────────────────┐               ┌──────────────────┐           ┌────────────────┐
   │  React Dashboard  │ ──HTTP──►     │    NestJS API     │ ──SQL──► │  PostgreSQL     │
   │  (apps-unaluka)   │ ◄──JSON──    │                   │ ◄──────  │  34 tablas      │
   └───────────────────┘               │  1. Controller    │           │  860+ campos    │
                                       │     (recibe)      │           └────────────────┘
                                       │  2. Service       │
                                       │     (procesa)     │
                                       │  3. Repository    │
                                       │     (guarda)      │
                                       └──────────────────┘
```

**3 capas simples:**
- **Controller** = el mozo (recibe el pedido del usuario via HTTP)
- **Service** = el chef (aplica reglas de negocio, valida datos, coordina)
- **Repository/Entity** = el almacén (lee y escribe en la base de datos)

---

## 2. STACK TECNOLÓGICO

| Componente | Tecnología | Versión | Justificación |
|-----------|-----------|---------|---------------|
| Framework | NestJS | 10.x | Estructura clara, módulos, inyección de dependencias |
| Lenguaje | TypeScript | 5.x | Tipos estáticos previenen errores |
| ORM | TypeORM | 0.3.x | Compatible con PostgreSQL, patrón Data Mapper |
| Base de datos | PostgreSQL | 18.x | Ya creada en DigitalOcean con 34 tablas |
| Validación | class-validator + class-transformer | 0.14.x | Validación automática de DTOs |
| Auth | Passport + JWT | - | Reusar patrón de apis-unalukaglobal |
| Documentación | Swagger/OpenAPI | - | Auto-genera docs navegables de tu API |
| Testing | Jest | - | Unit + Integration tests |

### Diferencias clave vs backend actual (apis-unalukaglobal)

| Aspecto | Backend actual | ERP BackInstinc nuevo |
|---------|---------------|-------------------|
| DB | MySQL 8 | **PostgreSQL 18** |
| PKs | UUID strings | **INT auto-increment** (preservar IDs de NocoDB) |
| Sync | `synchronize: true` | **`synchronize: false`** + migrations |
| Schema | 35 entidades sueltas | **34 tablas con 28 FKs** normalizadas |
| FKs | Guardados como string UUID | **TypeORM @ManyToOne/@OneToMany** relations reales |
| Enums | Pocos, en código | **59 enums** mapeados a PostgreSQL |

---

## 3. ARQUITECTURA DE LA BASE DE DATOS

### 3.1 Mapa de Tablas (34 tablas en 8 bloques)

```
┌─────────────────────────────────────────────────────────────────────┐
│                          CORE (9 tablas)                            │
│                                                                     │
│  clients ──< addresses                                              │
│     │            │                                                  │
│     └──< orders ─┘                                                  │
│            │                                                        │
│            ├──< order_items ──< purchases ──< trackings             │
│            │                                      │    │            │
│            ├──< dispatches ──< dispatch_items      │    │            │
│            │                       │              │    │            │
│            │                  order_items ◄────────┘    │            │
│            │                                           │            │
│            │                                    shipments            │
│            │                               warehouse_receipts        │
│            └──< payments                                            │
│            └──< invoices                                            │
└─────────────────────────────────────────────────────────────────────┘

┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
│  PRODUCTO (3)    │  │  FINANCIERO (7)  │  │  LOGISTICA (3)   │
│  sku_master      │  │  payments        │  │  warehouse_rcpts │
│  categories      │  │  invoices        │  │  consignees      │
│  pricing_rules   │  │  cashflow        │  │  traveler_pays   │
│                  │  │  bank_recon      │  └──────────────────┘
│                  │  │  credit_cards    │
│                  │  │  courier_settle  │  ┌──────────────────┐
│                  │  │  customs_holds   │  │  RRHH (2)        │
└──────────────────┘  └──────────────────┘  │  employees       │
                                            │  attendance_logs │
┌──────────────────┐  ┌──────────────────┐  └──────────────────┘
│  OPERACIONES (3) │  │  COMERCIAL (3)   │
│  incidents       │  │  sales_targets   │  ┌──────────────────┐
│  reviews         │  │  mkp_commissions │  │  SISTEMA (4)     │
│  inventory_cnt   │  │  sales_channels  │  │  legal_entities  │
└──────────────────┘  └──────────────────┘  │  audit_log       │
                                            │  payment_requests│
                                            │  stock_requests  │
                                            └──────────────────┘
```

### 3.2 Foreign Keys (28 relaciones)

```
addresses.client_id                  → clients.id
orders.client_id                     → clients.id
orders.address_id                    → addresses.id
orders.legal_entity_id               → legal_entities.id
order_items.order_id                 → orders.id
purchases.item_id                    → order_items.id
trackings.purchase_id                → purchases.id
trackings.shipment_id                → shipments.id
trackings.whr_id                     → warehouse_receipts.id
dispatches.order_id                  → orders.id
dispatches.address_id                → addresses.id
dispatch_items.dispatch_id           → dispatches.id
dispatch_items.item_id               → order_items.id
pricing_rules.sku                    → sku_master.sku
payments.order_id                    → orders.id
invoices.order_id                    → orders.id
invoices.legal_entity_id             → legal_entities.id
cashflow_entries.legal_entity_id     → legal_entities.id
bank_reconciliations.legal_entity_id → legal_entities.id
courier_settlements.shipment_id      → shipments.id
customs_holds.shipment_id            → shipments.id
customs_holds.order_id               → orders.id
traveler_payments.order_id           → orders.id
incidents.order_id                   → orders.id
incidents.item_id                    → order_items.id
reviews.dispatch_id                  → dispatches.id
inventory_counts.sku                 → sku_master.sku
employees.legal_entity_id            → legal_entities.id
attendance_logs.employee_id          → employees.id
```

### 3.3 Cadena Principal (Order Lifecycle)

```
clients (1) ──< orders (N) ──< order_items (N) ──< purchases (N) ──< trackings (N)
                                                                          │
                                                                     shipments (N:1)
                                                                     warehouse_receipts (N:1)
```

**Flujo de datos:** Un cliente tiene N órdenes → cada orden tiene N items → cada item tiene N compras (facturas) → cada compra tiene N trackings → N trackings se agrupan en 1 shipment (valija).

### 3.4 Datos Actuales (verificado en vivo 2026-03-21)

| Entidad | Registros | Crecimiento/mes |
|---------|-----------|-----------------|
| Orders | 24,928 | ~1,000-1,500 |
| Order Items | 31,014 | ~1,500 |
| Clients | 19,519 | ~500 |
| Purchases | ~35,000 | ~2,000 |
| Trackings | ~50,000 | ~3,000 |
| WHRs | ~21,000 | ~1,500 |
| Dispatches | ~13,000 | ~800 |

**Proyección 1 año:** ~300,000+ registros totales.

---

## 4. MÁQUINAS DE ESTADO (Business Rules)

### 4.1 order_items.status — 20 estados (MÁQUINA MAESTRA)

**Principio clave:** Todo item empieza en **Validación de Pago**. Admin valida el comprobante de pago y luego:
- **Internacional** → pasa a "Pendiente Compra" (hay que comprar en USA)
- **Stock** → pasa directo a "Almacén Nacional" (ya está en bodega, salta 9 estados)
- **Contra Entrega (COD)** → salta Validación de Pago, entra directo a Pendiente Compra o Almacén Nacional

```
                         ┌─────────────────────────────────────────┐
                         │            ORDEN CREADA                  │
                         └──────────────────┬──────────────────────┘
                                            │
                                            ▼
                              ┌──────────────────────────┐
                              │  VALIDACIÓN DE PAGO (1)   │ ◄── START
                              │  Admin valida comprobante │
                              └─────┬──────────────┬─────┘
                                    │              │
                           is_stock?│              │ is_internacional?
                                    │              │
                    ┌───────────────┘              └──────────────┐
                    │ (salta compra                               │
                    │  y tracking)                                ▼
                    │                              ┌──────────────────────────┐
                    │                              │  PENDIENTE COMPRA (2)    │
                    │                              └─────┬──────────────┬─────┘
                    │                                    │              │
                    │                              compró│         problema?
                    │                                    ▼              ▼
                    │                    ┌───────────────────┐  ┌────────────────────┐
                    │                    │   COMPRADO (3)     │  │PENDIENTE RECOMPRA  │
                    │                    └────────┬──────────┘  │       (4)           │
                    │                             │             └────────┬───────────┘
                    │                             │                      ▼
                    │                             │             ┌────────────────────┐
                    │                             │             │  RECOMPRADO (5)     │
                    │                             │             └────────┬───────────┘
                    │                             ▼                      │
                    │                    ┌───────────────────────────────┘
                    │                    ▼
                    │         ┌──────────────────────────┐
                    │         │  COMPRA CONFIRMADA (6)    │
                    │         └─────────┬────────────────┘
                    │                   ▼
                    │         ┌──────────────────────────┐
                    │         │  ALMACÉN EXTRANJERO (7)   │
                    │         └─────────┬────────────────┘
                    │                   ▼
                    │         ┌──────────────────────────┐
                    │         │     EN TRÁNSITO (8)       │
                    │         └─────┬──────────────┬─────┘
                    │               │              │
                    │          ok   │         customs issue
                    │               │              ▼
                    │               │    ┌──────────────────┐
                    │               │    │  CANAL ROJO (9)   │
                    │               │    └────────┬─────────┘
                    │               ▼             │
                    │         ┌────────────────────────────┐
                    │         │   ALMACÉN PARCIAL (10)      │── all items ──┐
                    │         └────────────────────────────┘                │
                    │                                                       │
                    ▼                                                       ▼
          ┌──────────────────────────┐◄─────────────────────────────────────┘
          │   ALMACÉN NACIONAL (11)  │ ◄── Stock entra AQUÍ directo
          └─────────┬────────────────┘
                    │
          ┌─────────┴──────────────────────┐
          │                                │
          ▼                                ▼
┌──────────────────────────┐  ┌──────────────────────────┐
│  EN COORDINACIÓN (12)    │  │  VALIDACIÓN RESTANTE (13)│
│  Coordinar entrega       │  │  Cobrar restante 30%     │
└─────────┬────────────────┘  └──────────┬───────────────┘
          │                              │ pagó → vuelve a
          ▼                              │ Almacén Nacional
┌──────────────────────────┐             │
│     FACTURADO (14)       │◄────────────┘
│  Generar boleta/factura  │
└─────────┬────────────────┘
          ▼
┌──────────────────────────┐
│  PENDIENTE DESPACHO (15) │
│  Picking & Packing       │
└─────────┬────────────────┘
          ▼
┌──────────────────────────┐
│       EN RUTA (16)       │
│  Con courier             │
└─────────┬────────────────┘
          ▼
┌──────────────────────────┐
│     COMPLETADO (17)      │
│  Entregado               │
└──────────────────────────┘

═══════════════════════════════════════════════════
ESTADOS LATERALES:
═══════════════════════════════════════════════════
  CANCELADO (18)     ◄── desde cualquier estado activo (no Completado/Devuelto)
  DEVUELTO (19)      ◄── solo desde En ruta o Completado
  OBSERVACIÓN (20)   ◄── desde cualquier estado activo
                     ──► vuelve al estado anterior (guarda previous_state)
```

### Resumen: Dos caminos según tipo de producto

**Internacional (12+ estados, flujo completo):**
```
Validación de Pago → Pendiente Compra → Comprado → Compra Confirmada
→ Almacén Extranjero → En tránsito → [Canal Rojo?] → [Almacén Parcial?]
→ Almacén Nacional → [Validación Restante?] → En coordinación
→ Facturado → Pendiente Despacho → En ruta → Completado
```

**Stock (7 estados, atajo):**
```
Validación de Pago → Almacén Nacional → [Validación Restante?]
→ En coordinación → Facturado → Pendiente Despacho → En ruta → Completado
```

**Contra Entrega + Stock (más corto posible):**
```
Almacén Nacional → En coordinación → Facturado → Pendiente Despacho
→ En ruta → Completado (requiere cobro COD antes de marcar)
```

### 4.2 Tabla de Transiciones Detallada

| # | Desde | Hacia | Trigger | Quién | Validaciones |
|---|-------|-------|---------|-------|-------------|
| 1 | Validación de Pago | Pendiente Compra | Admin valida pago | Admin | Comprobante subido; monto >= 70% (parcial) o 100%; producto es internacional |
| 2 | Validación de Pago | Almacén Nacional | Admin valida pago | Admin | Comprobante subido; producto es stock; inventario verificado |
| 3 | Pendiente Compra | Comprado | Comprador compra en proveedor | Comprador | Invoice #, proveedor, precio USD registrados |
| 4 | Comprado | Compra Confirmada | Proveedor confirma envío | Admin/Bot | Tracking number USA registrado |
| 5 | Comprado | Pendiente Recompra | Problema con compra | Admin | Razón documentada |
| 6 | Pendiente Recompra | Recomprado | Recompra ejecutada | Comprador | Nueva factura registrada |
| 7 | Pendiente Recompra | Pendiente Compra | Cambiar proveedor | Admin | Intento anterior logueado |
| 8 | Recomprado | Compra Confirmada | Recompra confirmada | Admin | Nuevo tracking registrado |
| 9 | Compra Confirmada | Almacén Extranjero | Llega a warehouse Miami | Logística | WHR confirmado |
| 10 | Almacén Extranjero | En tránsito | Embarcado a Perú | Logística | Manifiesto de embarque |
| 11 | En tránsito | Almacén Nacional | Llega a Lima, aduanas OK | Logística | Docs aduaneros OK |
| 12 | En tránsito | Canal Rojo | Aduanas inspecciona | Logística/Sistema | Notificación canal rojo |
| 13 | En tránsito | Almacén Parcial | Llegan algunos items | Logística | Conteo parcial |
| 14 | Canal Rojo | Almacén Nacional | Inspección aprobada | Logística | Certificado liberación |
| 15 | Almacén Parcial | Almacén Nacional | Llegan los items restantes | Logística | Conteo completo |
| 16 | Almacén Nacional | En coordinación | Coordinar entrega | Admin | Items verificados en bodega |
| 17 | Almacén Nacional | Validación Restante | Falta pago restante 30% | Admin | `remaining_payment > 0` |
| 18 | Validación Restante | Almacén Nacional | Cliente paga restante | Admin | Comprobante validado |
| 19 | En coordinación | Facturado | Fecha confirmada, factura | Admin | Fecha/hora entrega, dirección OK |
| 20 | Facturado | Pendiente Despacho | Factura lista | Admin | Invoice # SUNAT generado |
| 21 | Pendiente Despacho | En ruta | Entregado a courier | Logística | Tracking courier, despacho creado |
| 22 | En ruta | Completado | Cliente recibe | Logística | Foto entrega; COD: pago cobrado |
| 23 | En ruta | Devuelto | Entrega fallida | Logística | Razón documentada |
| 24 | Completado | Devuelto | Devolución post-entrega | Admin | Dentro de ventana, razón |
| 25 | Cualquier activo | Cancelado | Cancelar | Admin | Razón, cálculo reembolso |
| 26 | Cualquier activo | Observación | Poner en hold | Admin | Razón; guarda `previous_state` |
| 27 | Observación | (estado anterior) | Resuelto | Admin | Resolución documentada |

### 4.3 Propagación de Estado (Cross-Table)

El `order_items.status` es el **estado maestro** y se propaga desde las entidades hijas:

```typescript
// Cuando purchase cambia estado → actualizar order_item
purchase.purchase_status = 'Comprado'        → item.status = 'Comprado'
purchase.purchase_status = 'Compra Validada' → item.status = 'Compra Confirmada'

// Cuando tracking cambia estado → actualizar order_item
tracking.tracking_status = 'En Transito'     → item.status = 'En tránsito'
tracking.tracking_status = 'Recepcionado'    → item.status = 'Almacén Nacional'

// Cuando dispatch cambia estado → actualizar order_item
dispatch.dispatch_status = 'En Ruta'         → item.status = 'En ruta'
dispatch.dispatch_status = 'Completado'      → item.status = 'Completado'

// El status de ORDER se calcula automáticamente:
// = el estado MÁS ATRASADO de todos sus items
// Todos items Completado → order = Completada
// Todos items Cancelado  → order = Cancelada
// Mezcla                 → order = Activa
```

### 4.4 Otras Máquinas de Estado

**purchases.purchase_status (6 estados):**
```
Pendiente Compra → Comprado → Compra Validada → Almacén Extranjero
                      ↓
               Pendiente Recompra → Recomprado → Compra Validada
```

**trackings.tracking_status (11 estados):**
```
Pendiente → Compra Validada → Almacén Extranjero → Pendiente Embarque
→ En Tránsito → [Detenciones] → Por Recepcionar → Recepcionado
→ Revisión de Producto → Pendiente Odoo → Subido a Odoo
```

**shipments.shipment_status (7 estados):**
```
Preparando → Registrado → Embarcado → En Tránsito → En Aduana → Recibido
                                                        ↓
                                                   Canal Rojo → Recibido
```

**dispatches.dispatch_status (7 estados):**
```
Listo para Entrega → Picking y Packing → En Ruta → Completado
                                            ↓
                                    Incidencias de Envío → Logística Inversa
```

**payments.status (3 estados):**
```
Pendiente → Validado
         → Rechazado
```

---

## 5. PROCESO DE NEGOCIO END-TO-END

### Fase 1: VENTA (Intake)
1. Cliente pide por: Web, WhatsApp, Marketplace, Instagram, Shopify
2. Sistema genera `order_number`: `UP` + padded ID (UP1015983)
3. Vendedor asignado (UL4, UL5, UL18, etc.)
4. Pago validado (Adelanto/Total)
5. Orden clasificada: Internacional / Stock / Local
6. Empresa asignada: LUKEAR, SALTALTO, OLIND, BENGA

### Fase 2: COMPRA (Internacional)
1. Comprador (UL9, UL12) compra en Amazon/eBay/Nike/etc.
2. Código de Compra generado (6 chars alfanuméricos)
3. Factura, tarjeta de crédito, tienda, tracking USA registrados
4. Costos USD capturados: subtotal + taxes + shipping + extras
5. Posible On Hold o Recompra

### Fase 3: TRACKING INTERNACIONAL
1. Tracking number USA asignado
2. Courier USA entrega a warehouse Miami (Alexim)
3. WHR generado (WR0870957)
4. Coincidencia USA validada

### Fase 4: EMBARQUE (Tránsito Internacional)
1. Alexim consolida en "valijas" (shipments)
2. Consignatario asignado (DNI válido requerido)
3. Envío aéreo: Miami → Lima (~7-14 días)
4. Aduanas: Canal Verde (pasa) o Canal Rojo (inspección)

### Fase 5: ALMACÉN NACIONAL
1. Producto llega a bodega Lima
2. Escaneo de código de barras (validación: no puede ser SKU, ASIN, ni "false")
3. Registrado en ERP backend (inventario)
4. Inventario semanal: ERP vs físico

### Fase 6: COORDINACIÓN POST-VENTA
1. Contacto con cliente para coordinar entrega
2. Cobro de restante (si pago parcial)
3. Tipo de entrega asignado: domicilio, agencia, recojo, contra entrega

### Fase 7: DESPACHO (Última Milla)
1. Picking & Packing
2. Courier: Olva, We Go, Siman, Logis Pro, Uber Flash
3. Código de despacho (OLV_0016)
4. Despachos parciales soportados
5. Foto antes y después de envío

### Fase 8: POST-ENTREGA
1. Review automatizado al cliente
2. Incidencias: robo, pérdida, reagendado, producto erróneo
3. Logística inversa (devoluciones)

---

## 6. INTEGRACIONES

### Principios fundamentales:
1. **NocoDB queda descontinuado** — NO se crea ninguna conexión, referencia ni integración con NocoDB
2. **Odoo se usa SOLO para facturación electrónica SUNAT** — certificados digitales de SUNAT están en Odoo, nada más. No contabilidad, no contactos, no inventario
3. **erp-backinstinc ES la fuente de verdad** para toda la operación

| Sistema | Protocolo | Qué hace | Backend responsable |
|---------|----------|----------|-------------------|
| **Shopify** | REST API | Sync órdenes de 3 tiendas (Unaluka, Aztra, Ikigai) | erp-backinstinc |
| **Odoo (SOLO SUNAT)** | JSON-RPC 2.0 | Emisión de comprobantes electrónicos (boletas/facturas SUNAT) | erp-integrations (bridge) |
| **N8n** | Webhooks | Automatizaciones de estado, notificaciones | erp-backinstinc (emite webhooks) |
| **Instagram** | MQTT + REST | DMs multi-cuenta para marketing/deals | instagram-api-service |
| **DigitalOcean Spaces** | S3 API | Archivos, imágenes, documentos | erp-backinstinc |
| **DeepSeek AI** | REST | IA para pricing, parsing, clasificación | erp-backinstinc |
| **Brevo** | REST | Email transaccional y marketing | erp-backinstinc |
| **apis-unalukaglobal** | HTTP interno | Funciones existentes (cotizador, scraper, Agent Deals) | erp-backinstinc consume |

### Regla: Odoo es solo un puente SUNAT
- `erp-integrations` (FastAPI) maneja la comunicación JSON-RPC con Odoo
- Solo se usa para: generar boletas/facturas electrónicas con certificado SUNAT
- NO se usa para: contactos, órdenes de venta, inventario, pagos, contabilidad
- El ERP backend nuevo es la fuente de verdad para TODO lo demás

---

## 7. ESTRUCTURA DEL PROYECTO

```
erp-backinstinc/
├── src/
│   ├── main.ts                          # Bootstrap: CORS, pipes, guards, swagger
│   ├── app.module.ts                    # Root module
│   │
│   ├── config/
│   │   ├── database.config.ts           # PostgreSQL connection (TypeORM)
│   │   ├── env.validation.ts            # Validar .env con class-validator
│   │   └── constants.ts                 # Constantes globales
│   │
│   ├── shared/
│   │   ├── dto/
│   │   │   ├── pagination.dto.ts        # PageDto, PageMetaDto
│   │   │   └── api-response.dto.ts      # { data, meta, error }
│   │   ├── enums/
│   │   │   ├── order-item-status.enum.ts
│   │   │   ├── purchase-status.enum.ts
│   │   │   ├── tracking-status.enum.ts
│   │   │   ├── shipment-status.enum.ts
│   │   │   ├── dispatch-status.enum.ts
│   │   │   └── payment-status.enum.ts
│   │   ├── exceptions/
│   │   │   ├── http-exception.filter.ts # Formato de error centralizado
│   │   │   └── business.exception.ts    # Excepciones de dominio
│   │   ├── guards/
│   │   │   ├── jwt-auth.guard.ts
│   │   │   └── roles.guard.ts
│   │   ├── decorators/
│   │   │   ├── public.decorator.ts      # @Public() para rutas sin auth
│   │   │   └── roles.decorator.ts       # @Roles('admin')
│   │   ├── interceptors/
│   │   │   ├── transform.interceptor.ts # Wrap response en { data, meta }
│   │   │   └── timeout.interceptor.ts
│   │   ├── pipes/
│   │   │   └── parse-int.pipe.ts
│   │   └── utils/
│   │       ├── state-machine.ts         # Validador de transiciones
│   │       └── exchange-rate.ts
│   │
│   ├── modules/
│   │   ├── auth/                        # Sprint 1
│   │   │   ├── auth.module.ts
│   │   │   ├── auth.controller.ts
│   │   │   ├── auth.service.ts
│   │   │   ├── strategies/
│   │   │   │   └── jwt.strategy.ts
│   │   │   └── dto/
│   │   │
│   │   ├── core/                        # Sprint 1-2
│   │   │   ├── clients/
│   │   │   │   ├── clients.module.ts
│   │   │   │   ├── clients.controller.ts
│   │   │   │   ├── clients.service.ts
│   │   │   │   ├── entities/
│   │   │   │   │   └── client.entity.ts
│   │   │   │   └── dto/
│   │   │   │       ├── create-client.dto.ts
│   │   │   │       ├── update-client.dto.ts
│   │   │   │       └── query-client.dto.ts
│   │   │   ├── addresses/               # Misma estructura
│   │   │   ├── orders/
│   │   │   ├── order-items/
│   │   │   ├── purchases/               # Sprint 2
│   │   │   ├── trackings/               # Sprint 3
│   │   │   ├── shipments/               # Sprint 3
│   │   │   ├── dispatches/              # Sprint 5
│   │   │   └── dispatch-items/          # Sprint 5
│   │   │
│   │   ├── financiero/                  # Sprint 4
│   │   │   ├── payments/
│   │   │   └── invoices/
│   │   │
│   │   ├── logistica/                   # Sprint 3
│   │   │   ├── warehouse-receipts/
│   │   │   └── consignees/
│   │   │
│   │   └── sistema/                     # Sprint 1
│   │       ├── legal-entities/
│   │       └── audit-log/
│   │
│   └── infrastructure/
│       └── database/
│           ├── typeorm.module.ts         # TypeORM config
│           ├── migrations/              # Schema migrations
│           └── seeds/                   # Seed data (legal_entities, channels)
│
├── test/
│   ├── unit/
│   └── integration/
│
├── .env.example
├── .env
├── nest-cli.json
├── tsconfig.json
├── tsconfig.build.json
├── package.json
└── docker-compose.yml                   # PostgreSQL local
```

---

## 8. API DESIGN

### Base URL: `/api/v1`

### 8.1 Endpoints Core

```
# CLIENTS
GET    /api/v1/clients                    # Listar (paginado, filtros)
POST   /api/v1/clients                    # Crear
GET    /api/v1/clients/:id                # Obtener
PATCH  /api/v1/clients/:id                # Actualizar
GET    /api/v1/clients/:id/orders         # Órdenes del cliente
GET    /api/v1/clients/:id/addresses      # Direcciones

# ADDRESSES
POST   /api/v1/addresses                  # Crear
PATCH  /api/v1/addresses/:id              # Actualizar
DELETE /api/v1/addresses/:id              # Eliminar

# ORDERS
GET    /api/v1/orders                     # Listar + filtros
POST   /api/v1/orders                     # Crear orden (con items)
GET    /api/v1/orders/:id                 # Detalle completo
PATCH  /api/v1/orders/:id                 # Actualizar
POST   /api/v1/orders/:id/confirm         # Confirmar
POST   /api/v1/orders/:id/cancel          # Cancelar (con razón)

# ORDER ITEMS
POST   /api/v1/orders/:id/items           # Agregar item
PATCH  /api/v1/order-items/:id            # Actualizar item
PATCH  /api/v1/order-items/:id/status     # Transición de estado

# PURCHASES
POST   /api/v1/order-items/:id/purchases  # Crear compra para item
PATCH  /api/v1/purchases/:id              # Actualizar
PATCH  /api/v1/purchases/:id/status       # Transición de estado

# TRACKINGS
POST   /api/v1/purchases/:id/trackings   # Crear tracking
PATCH  /api/v1/trackings/:id/status       # Transición de estado

# SHIPMENTS
GET    /api/v1/shipments                  # Listar
POST   /api/v1/shipments                  # Crear embarque
PATCH  /api/v1/shipments/:id/status       # Transición de estado

# DISPATCHES
POST   /api/v1/dispatches                 # Crear despacho
POST   /api/v1/dispatches/:id/items       # Agregar items al despacho
PATCH  /api/v1/dispatches/:id/status      # Transición de estado
```

### 8.2 Endpoints Financiero

```
# PAYMENTS
POST   /api/v1/orders/:id/payments        # Registrar pago
PATCH  /api/v1/payments/:id/validate      # Validar pago
PATCH  /api/v1/payments/:id/reject        # Rechazar pago

# INVOICES
GET    /api/v1/invoices                   # Listar con filtros
POST   /api/v1/invoices                   # Crear factura
```

### 8.3 Formato de Respuesta Estándar

```json
{
  "data": { "id": 1, "order_number": "UP1015983", "..." },
  "meta": { "page": 1, "limit": 20, "total": 24928 },
  "error": null
}
```

```json
{
  "data": null,
  "meta": null,
  "error": {
    "code": "INVALID_STATE_TRANSITION",
    "message": "No se puede pasar de 'Pendiente Compra' a 'Completado'",
    "details": { "currentStatus": "Pendiente Compra", "requestedStatus": "Completado" },
    "traceId": "abc-123"
  }
}
```

### 8.4 Convenciones

| Regla | Ejemplo |
|-------|---------|
| Recursos en plural | `/orders`, `/clients`, `/trackings` |
| Kebab-case en URLs | `/order-items`, `/warehouse-receipts` |
| Query params para filtros | `?status=Comprado&from=2026-01-01&seller=UL4` |
| Paginación | `?page=1&limit=20` |
| Acciones como POST | `POST /orders/:id/confirm` (no `PATCH /orders/:id { status: 'confirmed' }`) |
| Versionamiento | `/api/v1/...` |

---

## 9. DECISIONES TÉCNICAS

### 9.1 synchronize: false SIEMPRE
```typescript
// database.config.ts
{
  type: 'postgres',
  schema: 'erp',
  synchronize: false,  // NUNCA true — usar migrations
}
```

### 9.2 Validación Global
```typescript
// main.ts
app.useGlobalPipes(new ValidationPipe({
  whitelist: true,            // Remueve campos no declarados en el DTO
  forbidNonWhitelisted: true, // Error si envían campos extra
  transform: true,            // Auto-convierte strings a números, etc.
}));
```

### 9.3 Transacciones para Writes Multi-tabla
```typescript
// Ejemplo: crear orden con items
async createOrder(dto: CreateOrderDto) {
  return this.dataSource.transaction(async (manager) => {
    const order = manager.create(Order, { ...dto, items: undefined });
    const savedOrder = await manager.save(order);

    const items = dto.items.map(i =>
      manager.create(OrderItem, { ...i, orderId: savedOrder.id })
    );
    await manager.save(items);

    return savedOrder;
  });
}
```

### 9.4 State Machine Validator
```typescript
// shared/enums/order-item-status.enum.ts
export enum EstadoPV {
  VALIDACION_PAGO      = 'Validación de Pago',
  PENDIENTE_COMPRA     = 'Pendiente Compra',
  COMPRADO             = 'Comprado',
  PENDIENTE_RECOMPRA   = 'Pendiente Recompra',
  RECOMPRADO           = 'Recomprado',
  COMPRA_CONFIRMADA    = 'Compra Confirmada',
  ALMACEN_EXTRANJERO   = 'Almacén Extranjero',
  EN_TRANSITO          = 'En tránsito',
  CANAL_ROJO           = 'Canal Rojo',
  ALMACEN_PARCIAL      = 'Almacén Parcial',
  ALMACEN_NACIONAL     = 'Almacén Nacional',
  EN_COORDINACION      = 'En coordinación',
  VALIDACION_RESTANTE  = 'Validación Restante',
  FACTURADO            = 'Facturado',
  PENDIENTE_DESPACHO   = 'Pendiente Despacho',
  EN_RUTA              = 'En ruta',
  COMPLETADO           = 'Completado',
  CANCELADO            = 'Cancelado',
  DEVUELTO             = 'Devuelto',
  OBSERVACION          = 'Observación',
}

// shared/utils/state-machine.ts
export const VALID_TRANSITIONS: Record<EstadoPV, EstadoPV[]> = {
  // ── ENTRY (START) ──
  [EstadoPV.VALIDACION_PAGO]: [
    EstadoPV.PENDIENTE_COMPRA,    // Internacional: proceder a compra
    EstadoPV.ALMACEN_NACIONAL,    // Stock: saltar a bodega
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],

  // ── FLUJO DE COMPRA (Solo Internacional) ──
  [EstadoPV.PENDIENTE_COMPRA]: [
    EstadoPV.COMPRADO,
    EstadoPV.PENDIENTE_RECOMPRA,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.COMPRADO]: [
    EstadoPV.COMPRA_CONFIRMADA,
    EstadoPV.PENDIENTE_RECOMPRA,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.PENDIENTE_RECOMPRA]: [
    EstadoPV.RECOMPRADO,
    EstadoPV.PENDIENTE_COMPRA,   // Intentar con otro proveedor
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.RECOMPRADO]: [
    EstadoPV.COMPRA_CONFIRMADA,
    EstadoPV.PENDIENTE_RECOMPRA, // Recompra también falló
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.COMPRA_CONFIRMADA]: [
    EstadoPV.ALMACEN_EXTRANJERO,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],

  // ── FLUJO LOGÍSTICO / TRÁNSITO ──
  [EstadoPV.ALMACEN_EXTRANJERO]: [
    EstadoPV.EN_TRANSITO,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.EN_TRANSITO]: [
    EstadoPV.ALMACEN_PARCIAL,
    EstadoPV.ALMACEN_NACIONAL,
    EstadoPV.CANAL_ROJO,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.CANAL_ROJO]: [
    EstadoPV.ALMACEN_PARCIAL,
    EstadoPV.ALMACEN_NACIONAL,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.ALMACEN_PARCIAL]: [
    EstadoPV.ALMACEN_PARCIAL,    // Más items llegan pero no todos
    EstadoPV.ALMACEN_NACIONAL,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],

  // ── FLUJO BODEGA → ENTREGA (compartido Internacional & Stock) ──
  [EstadoPV.ALMACEN_NACIONAL]: [
    EstadoPV.EN_COORDINACION,
    EstadoPV.VALIDACION_RESTANTE,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.EN_COORDINACION]: [
    EstadoPV.FACTURADO,
    EstadoPV.VALIDACION_RESTANTE,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.VALIDACION_RESTANTE]: [
    EstadoPV.ALMACEN_NACIONAL,   // Restante pagado → vuelve al flujo
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.FACTURADO]: [
    EstadoPV.PENDIENTE_DESPACHO,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.PENDIENTE_DESPACHO]: [
    EstadoPV.EN_RUTA,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],
  [EstadoPV.EN_RUTA]: [
    EstadoPV.COMPLETADO,
    EstadoPV.DEVUELTO,
    EstadoPV.CANCELADO,
    EstadoPV.OBSERVACION,
  ],

  // ── TERMINALES ──
  [EstadoPV.COMPLETADO]: [EstadoPV.DEVUELTO],
  [EstadoPV.CANCELADO]: [],
  [EstadoPV.DEVUELTO]: [],

  // ── LATERAL (vuelve al estado anterior guardado en previous_state) ──
  [EstadoPV.OBSERVACION]: [
    // Puede volver a CUALQUIER estado activo (controlado por previous_state)
    // o puede pasar a Cancelado
    ...Object.values(EstadoPV).filter(s =>
      s !== EstadoPV.CANCELADO && s !== EstadoPV.DEVUELTO && s !== EstadoPV.OBSERVACION
    ),
    EstadoPV.CANCELADO,
  ],
};

export function validateTransition(current: EstadoPV, next: EstadoPV): boolean {
  const allowed = VALID_TRANSITIONS[current];
  if (!allowed) return false;
  return allowed.includes(next);
}
```

### 9.5 Contra Entrega (COD) — Caso Especial
```typescript
// COD orders skip Validación de Pago
// payment_type = 'Contra Entrega' en la orden
// Al marcar En ruta → Completado, se valida que el pago fue cobrado

if (order.payment_type === 'Contra Entrega'
    && from === EstadoPV.EN_RUTA
    && to === EstadoPV.COMPLETADO) {
  if (!dispatch.cod_payment_collected) {
    throw new BusinessException('Debe cobrar el pago contra entrega antes de completar');
  }
}
```

### 9.6 Patrón de Entity (TypeORM para PostgreSQL)

```typescript
// modules/core/orders/entities/order.entity.ts
@Entity({ name: 'orders', schema: 'erp' })
export class Order {
  @PrimaryGeneratedColumn()
  id: number;

  @Column({ type: 'varchar', length: 20, nullable: true })
  order_number: string;  // GENERATED column in PG, readonly here

  @ManyToOne(() => Client, { nullable: true })
  @JoinColumn({ name: 'client_id' })
  client: Client;

  @Column({ nullable: true })
  client_id: number;

  @OneToMany(() => OrderItem, item => item.order)
  items: OrderItem[];

  @Column({ type: 'enum', enum: OrderStatus, default: OrderStatus.ACTIVA })
  order_status: OrderStatus;

  @CreateDateColumn()
  created_at: Date;

  @UpdateDateColumn()
  updated_at: Date;
}
```

---

## 10. SPRINT PLAN (6 sprints de 2 semanas)

### Sprint 1: Fundación (Semanas 1-2)
**Objetivo:** Proyecto funcional con primer módulo completo

| Tarea | Descripción |
|-------|-------------|
| Scaffold NestJS | Crear proyecto con estructura de carpetas |
| Config PostgreSQL | Conexión a DB existente (`unaluka-ultrainstinct`) |
| Auth module | JWT + Guards + @Public() decorator |
| Swagger | Auto-docs en `/api/docs` |
| **clients CRUD** | Controller + Service + Entity + DTOs completos |
| **addresses CRUD** | Con FK a clients |
| **legal_entities** | Seed data (LUKEAR, SALTALTO, OLIND, BENGA) |
| audit_log | Entity + Service básico |

**Entregable:** `GET /api/v1/clients` devuelve datos reales de la DB.

### Sprint 2: Core Pedidos (Semanas 3-4)
**Objetivo:** Ciclo completo de creación de orden

| Tarea | Descripción |
|-------|-------------|
| **orders CRUD** | Con validación de order_number generado |
| **order_items CRUD** | Con FK a orders, status machine |
| **purchases CRUD** | Con FK a order_items, purchase_status machine |
| Transacciones | Crear orden + items en una transacción |
| Status transitions | `POST /orders/:id/confirm`, `/cancel` |
| State machine util | validateTransition() para todos los estados |

**Entregable:** Crear una orden completa con items y compras via API.

### Sprint 3: Tracking + Logística (Semanas 5-6)
**Objetivo:** Seguimiento internacional operativo

| Tarea | Descripción |
|-------|-------------|
| **trackings CRUD** | Con FK a purchases, tracking_status machine |
| **shipments CRUD** | Con shipment_status machine |
| **warehouse_receipts** | WHR codes, status tracking |
| **consignees** | DNI validation, usage counting |
| Status propagation | tracking_status → order_item.status |
| v_master_operations | Query endpoint para vista maestro |

**Entregable:** Pipeline completo order → purchase → tracking → shipment.

### Sprint 4: Financiero MVP (Semanas 7-8)
**Objetivo:** Pagos y facturación básica

| Tarea | Descripción |
|-------|-------------|
| **payments CRUD** | Con validación/rechazo workflow |
| **invoices CRUD** | Con cálculo de márgenes |
| Role-based access | Admin-only para validar pagos |
| Reconciliación básica | Endpoint de reporte por mes |

**Entregable:** Registrar pago, validar, generar factura.

### Sprint 5: Despacho + Última Milla (Semanas 9-10)
**Objetivo:** Ciclo de entrega completo

| Tarea | Descripción |
|-------|-------------|
| **dispatches CRUD** | Con dispatch_status machine |
| **dispatch_items** | Bridge table, quantity validation |
| Incident linkage | FK a incidents |
| Status propagation | dispatch_status → order_item.status |
| Partial dispatches | Soporte para despachos parciales |

**Entregable:** Despachar items, transicionar a En Ruta, completar entrega.

### Sprint 6: Hardening + Go-Live Prep (Semanas 11-12)
**Objetivo:** Listo para producción

| Tarea | Descripción |
|-------|-------------|
| Performance | Índices, query optimization, N+1 fixes |
| Testing | Unit tests para services, integration tests para endpoints |
| Error handling | HttpExceptionFilter centralizado |
| Data reconciliation | Validar datos migrados vs NocoDB original |
| Deployment | CI/CD, PM2 config, backup/restore |
| Runbooks | Documentación operativa |

**Entregable:** Backend desplegado en UAT, validado contra datos reales.

---

## 11. MÓDULOS DIFERIDOS (NO construir aún)

| Módulo | Sprint Estimado | Razón de diferir |
|--------|----------------|-----------------|
| `reviews` | Sprint 7+ | Bajo impacto operacional |
| `sales_targets` | Sprint 7+ | Comercial puede esperar |
| `mkp_commissions` | Sprint 7+ | Referencia estática |
| `attendance_logs` | Sprint 8+ | RRHH separado |
| `bank_reconciliations` | Sprint 8+ | Alta complejidad financiera |
| `credit_card_transactions` | Sprint 8+ | Bajo volumen |
| `courier_settlements` | Sprint 7+ | Flujo avanzado |
| `customs_holds` | Sprint 7+ | Canal rojo es <5% de shipments |
| `pricing_rules` engine | Sprint 8+ | Evitar complejidad prematura |
| `stock_requests` | Sprint 7+ | Compras de stock |
| `traveler_payments` | Sprint 7+ | Viajeros son minoría |
| `inventory_counts` | Sprint 7+ | Inventario semanal puede esperar |
| `employees` | Sprint 8+ | RRHH separado |
| `cashflow_entries` | Sprint 8+ | Finanzas avanzadas |

---

## 12. RIESGOS Y MITIGACIONES

| # | Riesgo | Probabilidad | Impacto | Mitigación |
|---|--------|-------------|---------|-----------|
| 1 | **Migración de datos incorrecta** | Alta | Crítico | 4 mapping tables ya creadas, dry-run antes de cutover, reconciliación automática |
| 2 | **Over-engineering por principiantes** | Alta | Medio | Vertical slices: entregar módulo COMPLETO antes de empezar el siguiente |
| 3 | **Integridad de datos rota** | Media | Crítico | FKs + unique constraints desde día 1, transacciones en writes multi-tabla |
| 4 | **APIs inestables por cambios de reqs** | Media | Medio | Versionamiento `/api/v1`, DTOs como contratos, Swagger actualizado |
| 5 | **Debug difícil en producción** | Media | Alto | Logs estructurados con request ID, audit_log para mutaciones |
| 6 | **Estado inconsistente entre tablas** | Alta | Crítico | State machine validator obligatorio, propagación en transacciones |
| 7 | **Performance con 300K+ registros** | Baja | Medio | Índices ya definidos (76 custom), paginación obligatoria, no SELECT * |

---

## 13. KPIs QUE EL BACKEND DEBE CALCULAR

### Operacionales
- **Fulfillment time:** `order.completed_at - order.created_at`
- **Purchase delay:** `purchase.purchased_at - order.created_at` (target: < 2 días)
- **Items per status:** pipeline count por estado
- **Coincidencia USA rate:** % trackings con `coincidence_usa = true`
- **Canal Rojo rate:** % shipments en canal rojo (<5% esperado)

### Financieros
- **Margen bruto por item:** `sale_price_pen - (total_cost_usd * exchange_rate)`
- **Margen por canal:** agrupado por `sales_channel`
- **Overcost frequency:** compras con `overcost_amount > 0`
- **Payment collection rate:** % órdenes 100% pagadas

### Calidad
- **Incident rate:** incidencias por 100 órdenes
- **Cancellation rate:** items cancelados / total items
- **Inventory accuracy:** Odoo vs físico

---

## 14. CONEXIONES A BASE DE DATOS

### PostgreSQL — ERP (fuente de verdad)
```bash
ERP_PG_HOST=unaluka-ultrainstinct-do-user-22892824-0.g.db.ondigitalocean.com
ERP_PG_PORT=25060
ERP_PG_DATABASE=defaultdb
ERP_PG_SCHEMA=erp
ERP_PG_USERNAME=doadmin
ERP_PG_PASSWORD=${ERP_PG_PASSWORD}
ERP_PG_SSL_MODE=require
```

> **Nota:** NO hay conexión a NocoDB. NocoDB queda descontinuado por completo.
> La migración de datos se ejecuta en una terminal separada y es un proceso one-time.

---

## 15. ENUMS COMPLETOS (59 tipos)

### Core
| Campo | Valores |
|-------|---------|
| `clients.document_type` | DNI, CE, RUC |
| `orders.payment_type` | Total, Parcial, Contra Entrega |
| `orders.document_type` | Ticket, Ticket/Boleta, Ticket/Factura, Factura |
| `orders.order_status` | Activa, Cancelada, Completada |
| `order_items.status` | (20 valores — ver sección 4.1) |
| `order_items.purchase_type` | Internacional, Stock, Local |
| `order_items.transport_type` | Courier, Viajero |
| `order_items.division` | Beauty, Tech, Lifestyle and Living |
| `order_items.product_condition` | NUEVO, USADO, REFURBISH |
| `order_items.product_allowed` | Restringido, No Restringido |
| `order_items.cancellation_reason` | Cliente desistió, Demora proveedor, Error proveedor, Orden por error, Otros |
| `purchases.purchase_status` | Pendiente Compra, Comprado, Pendiente Recompra, Recomprado, Compra Validada, Almacén Extranjero |
| `purchases.reception_type` | Courier Extranjero, Viajero |
| `purchases.on_hold_reason` | Validación Tardía, Compra Despriorizada, Cotización Desfazada, Sin Stock/Preguntar, Revisar Descripción |
| `purchases.incident_followup` | Pendiente, Proveedor Contactado, Reembolso, Reclamo Desestimado, Reembolso Parcial |
| `trackings.tracking_status` | (11 valores — ver sección 4.3) |
| `trackings.classification` | Permitido, Restringido |
| `trackings.incident_type` | Producto Erróneo, Pérdida/Robo, Estafa, Robo, Demora proveedor, Fallas técnicas, Producto dañado, Retraso proveedor, Compra errónea |

### Shipments/Dispatch
| Campo | Valores |
|-------|---------|
| `shipments.canal` | Verde, Rojo |
| `shipments.shipment_status` | Preparando, Registrado, Embarcado, En Tránsito, En Aduana, Canal Rojo, Recibido |
| `shipments.payment_status` | Pendiente, Pagado, Rechazado |
| `dispatches.dispatch_status` | Listo para Entrega, Picking y Packing, En Ruta, Completado, Incidencias de Envío, Logística Inversa, Pendiente Recojo |
| `dispatches.incident_type` | Robo, Pérdida, Reagendado, Sin Stock |
| `dispatches.courier` | Olva, Logis Pro, We Go, Siman Xpress, Uber Flash, Recojo |

### Financiero
| Campo | Valores |
|-------|---------|
| `payments.currency` | PEN, USD |
| `payments.payment_type` | Pago Regular, Pago en 2 partes, Contra Entrega |
| `payments.deposit_type` | Adelanto, Restante, Total |
| `payments.status` | Pendiente, Validado, Rechazado |
| `invoices.purchase_type` | STOCK, INTERNACIONAL |
| `invoices.payment_status` | Pagadas, No pagadas |
| `cashflow_entries.movement_type` | Ingreso, Egreso |
| `cashflow_entries.expense_type` | Fijo mensual, Variable, Único |

### Producto
| Campo | Valores |
|-------|---------|
| `sku_master.product_condition` | Nuevo, Usado, Open Box, Refurbish |
| `sku_master.status` | Activo, Inactivo, Subido, Eliminado |
| `sku_master.erp_system` | Odoo, Bsale |
| `pricing_rules.channel` | Web, Directo, Agora, Ripley, MercadoLibre, Juntoz, Falabella, Yape |
| `pricing_rules.status` | Activo, Inactivo, Revisión |
| `sales_channels.channel_type` | Web, MKP, Directo, B2B, Otro |

### Otros
| Campo | Valores |
|-------|---------|
| `incidents.incident_group` | Compras, Almacén, Almacén USA, Despacho, Embarques, Proveedor, Viajero, Facturación, MKP, Comercial |
| `incidents.status` | En proceso, Gasto por aprobar, Gastos, No Debitado, Reembolsado |
| `employees.area` | Administración, Comercial, Logística, Marketing, Tecnología |
| `employees.status` | Vigente, No vigente |
| `payment_requests.request_type` | Pagos Varios, Reembolso Cliente, Reembolso Personal, Compra Local, Recompra |
| `warehouse_receipts.status` | Pending, Shipped, Received, Delivered |

---

## 16. CHECKLIST PRE-IMPLEMENTACIÓN

- [x] Schema PostgreSQL creado (34 tablas, 76 índices, 28 FKs)
- [x] Mapping tables para migración (4 tablas, 82,902 rows)
- [x] Análisis de procesos de negocio documentado
- [x] Propuesta de backend validada (Claude + Codex GPT-5.4)
- [x] Patrones del backend existente mapeados
- [x] API design definido
- [x] Sprint plan definido
- [x] State machine corregido (Validación de Pago como START, flujo Stock vs Internacional)
- [x] NocoDB eliminado de integraciones (descontinuado)
- [x] Odoo limitado a SOLO SUNAT (facturación electrónica)
- [ ] Proyecto NestJS scaffoldeado
- [ ] Entidades TypeORM creadas
- [ ] Primer módulo funcional (clients CRUD)
- [ ] Migración de datos ejecutada
- [ ] Tests de integración pasando
- [ ] Deploy a UAT

---

*Documento generado 2026-03-21, actualizado v1.1 por Claude (Arquitectura) + Codex GPT-5.4 (PM)*
*Fuentes: SCHEMA-SQL-UNALUKA.md, RESUMEN-DB-CREACION.md, ANALISIS-NOCODB-MIGRACION, RESUMEN-PREPARACION-MIGRACION, apis-unalukaglobal codebase, erp-integrations codebase*
*Correcciones v1.1: State machine (Validación de Pago como inicio), NocoDB descontinuado, Odoo solo SUNAT*
