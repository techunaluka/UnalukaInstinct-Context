# ERP BackInstinc — Execution Plan v3

**Motor:** Claude Code (Opus 4.6) + Subagentes + Codex (GPT-5.4)
**Validación:** /bucle-agentico entre cada fase (Analizar → Ejecutar → Verificar → Consolidar)
**Revisión:** Codex como PM en cada Gate
**Estimado total:** ~4-5 horas de ejecución efectiva

---

## ARQUITECTURA DE EJECUCIÓN

```
┌──────────────────────────────────────────────────────────────────┐
│                    CLAUDE CODE (Orquestador)                      │
│                    /bucle-agentico activo                         │
│                                                                   │
│  Para cada FASE:                                                  │
│    1. ANALIZAR  → Leer TASKS.md, identificar batch actual         │
│    2. PLANIFICAR → Asignar subagentes con skills                  │
│    3. EJECUTAR  → Lanzar subagentes en paralelo                   │
│    4. VERIFICAR → npm run build, validar output                   │
│    5. CONSOLIDAR → Marcar [x], commit, actualizar TASKS.md        │
│                                                                   │
│  GATE: /codex-partner review → Si OK → siguiente fase             │
│                              → Si NO → fix y re-review            │
└──────────────┬───────┬───────┬───────┬───────┬───────────────────┘
               │       │       │       │       │
          ┌────┘   ┌───┘   ┌───┘   ┌───┘   ┌───┘
          ▼        ▼       ▼       ▼       ▼
     Subagente  Subag.  Subag.  Subag.  Codex
     + Skill    + Skill + Skill + Skill  GPT-5.4
```

### Skills disponibles y cuándo usar cada uno

| Skill | Cuándo se usa | Subagentes que lo usan |
|-------|--------------|----------------------|
| `/senior-backend` | Scaffolding, controllers, services, modules NestJS | Todos los de código backend |
| `/database-design` | Entities TypeORM, relaciones, índices | Subagentes de entities |
| `/postgres-best-practices` | Queries, vista maestra, performance | Subagente de v_master_operations |
| `/testing` | Unit tests, integration tests, E2E | Subagentes de testing |
| `/code-reviewer` | Validación de calidad post-ejecución | Verificación en cada fase |
| `/codex-partner` | PM review en cada Gate | Gates entre fases |
| `/brainstorming` | Decisiones de arquitectura complejas | Solo si hay ambigüedad |
| `/simplify` | Refactor post-ejecución | Fase 3 hardening |
| `/debug-error` | Si algo falla durante ejecución | On-demand |

---

## FASE 0: SCAFFOLD + INFRAESTRUCTURA
**Tiempo estimado:** ~45 min
**Validación:** `npm run build` pasa sin errores

### Batch 0.1 — Proyecto base (Claude Code directo)
**Skill:** `/senior-backend`
**Tiempo:** ~10 min

| ID | Task | Est. | Status |
|----|------|------|--------|
| F0-01 | `nest new erp-backinstinc` + limpiar boilerplate | 2m | [x] |
| F0-02 | Instalar deps: @nestjs/typeorm, pg, class-validator, class-transformer, @nestjs/passport, passport-jwt, @nestjs/jwt, @nestjs/swagger | 2m | [x] |
| F0-03 | `tsconfig.json` strict + decorators + paths | 1m | [x] |
| F0-04 | `docker-compose.yml` PostgreSQL 18 local (port 5433) | 2m | [x] |
| F0-05 | `.env.example` + `.env` con credenciales ERP PG | 1m | [x] |
| F0-06 | `.gitignore` completo | 1m | [x] |
| F0-07 | `src/config/database.config.ts` — TypeORM PG, schema erp, SSL, sync:false | 3m | [x] |
| F0-08 | `src/config/env.validation.ts` — class-validator sobre process.env | 2m | [x] |
| F0-09 | `src/config/constants.ts` — UTC_LIMA, prefijos UP/IMP | 1m | [x] |
| F0-10 | `src/main.ts` — CORS, ValidationPipe, bodyParser, Swagger, port | 3m | [x] |

### Batch 0.2 — Shared layer (3 subagentes paralelos)
**Tiempo:** ~15 min (paralelo)

**Subagente A** — Skill: `/senior-backend` — DTOs + Pipes (~5 min)
| ID | Task | Est. |Status |
|----|------|------|-------|
| F0-11 | `shared/dto/pagination.dto.ts` — PageOptionsDto, PageMetaDto, PageDto | 3m | [x] |
| F0-12 | `shared/dto/api-response.dto.ts` — { data, meta, error } | 2m | [x] |
| F0-13 | `shared/pipes/parse-int.pipe.ts` | 1m | [x] |

**Subagente B** — Skill: `/senior-backend` — Auth + Guards (~10 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F0-14 | `shared/decorators/public.decorator.ts` @Public() | 1m | [x] |
| F0-15 | `shared/decorators/roles.decorator.ts` @Roles() | 1m | [x] |
| F0-16 | `shared/guards/jwt-auth.guard.ts` con reflector @Public() | 3m | [x] |
| F0-17 | `shared/guards/roles.guard.ts` | 2m | [x] |
| F0-18 | `modules/auth/` — module + controller + service + jwt.strategy | 5m | [x] |

**Subagente C** — Skill: `/senior-backend` — Interceptors + Exceptions (~5 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F0-19 | `shared/interceptors/transform.interceptor.ts` — wrap { data, meta } | 3m | [x] |
| F0-20 | `shared/interceptors/timeout.interceptor.ts` — 240s | 1m | [x] |
| F0-21 | `shared/exceptions/http-exception.filter.ts` — formato centralizado | 3m | [x] |
| F0-22 | `shared/exceptions/business.exception.ts` — INVALID_STATE_TRANSITION | 2m | [x] |

### Batch 0.3 — Enums + State Machine (1 subagente)
**Skill:** `/senior-backend` + `/database-design`
**Tiempo:** ~15 min

| ID | Task | Est. | Status |
|----|------|------|--------|
| F0-23 | Generar 44 enum files en `shared/enums/` + barrel `index.ts` | 8m | [x] |
| F0-24 | `shared/utils/state-machine.ts` — VALID_TRANSITIONS (6 máquinas) + validateTransition() | 5m | [x] |
| F0-25 | `shared/utils/state-propagation.ts` — mapeo purchase→item, tracking→item, dispatch→item | 3m | [x] |

### Checkpoint Fase 0
```
/bucle-agentico verificar:
  □ npm run build → sin errores
  □ Swagger accesible en localhost:3000/api/docs
  □ 44 enums exportados desde shared/enums/index.ts
  □ validateTransition() funciona para los 20 estados
```

### GATE 0 — Codex PM Review
```bash
/codex-partner "Review this NestJS scaffold: database.config (PG SSL schema erp),
state-machine (20 states, 27 transitions, Internacional vs Stock vs COD paths),
auth (JWT + @Public + @Roles). Check: architecture, security, completeness.
3 bullet points max per concern."
```
- [ ] **F0-GATE** Codex aprueba → avanzar a Fase 1

**Fase 0: 25 tasks | ~45 min | 3 subagentes + 1 gate**

---

## FASE 1: 34 ENTITIES EN PARALELO
**Tiempo estimado:** ~30 min (4 subagentes paralelos)
**Validación:** `npm run build` + todas las entities registradas en AppModule

### 4 subagentes simultáneos

**Subagente 1** — Skill: `/database-design` + `/senior-backend` — CORE (9 entities, ~15 min)
| ID | Task | Campos | FKs | Est. | Status |
|----|------|--------|-----|------|--------|
| F1-01 | `client.entity.ts` | 15 | 0 | 2m | [x] |
| F1-02 | `address.entity.ts` | 18 | 1 (client) | 2m | [x] |
| F1-03 | `order.entity.ts` | 38 | 3 (client, address, legal_entity) | 3m | [x] |
| F1-04 | `order-item.entity.ts` | 46 | 1 (order) | 3m | [x] |
| F1-05 | `purchase.entity.ts` | 53 | 1 (order_item) | 3m | [x] |
| F1-06 | `tracking.entity.ts` | 63 | 3 (purchase, shipment, whr) | 3m | [x] |
| F1-07 | `shipment.entity.ts` | 33 | 0 | 2m | [x] |
| F1-08 | `dispatch.entity.ts` | 36 | 2 (order, address) | 2m | [x] |
| F1-09 | `dispatch-item.entity.ts` | 7 | 2 (dispatch, order_item) | 1m | [x] |

**Subagente 2** — Skill: `/database-design` — FINANCIERO + LOGÍSTICA (10 entities, ~12 min)
| ID | Task | Campos | Est. | Status |
|----|------|--------|------|--------|
| F1-10 | `payment.entity.ts` | 17 | 2m | [x] |
| F1-11 | `invoice.entity.ts` | 58 | 3m | [x] |
| F1-12 | `cashflow-entry.entity.ts` | 22 | 1m | [x] |
| F1-13 | `bank-reconciliation.entity.ts` | 23 | 1m | [x] |
| F1-14 | `credit-card-transaction.entity.ts` | 16 | 1m | [x] |
| F1-15 | `courier-settlement.entity.ts` | 33 | 1m | [x] |
| F1-16 | `customs-hold.entity.ts` | 29 | 1m | [x] |
| F1-17 | `warehouse-receipt.entity.ts` | 18 | 1m | [x] |
| F1-18 | `consignee.entity.ts` | 18 | 1m | [x] |
| F1-19 | `traveler-payment.entity.ts` | 26 | 1m | [x] |

**Subagente 3** — Skill: `/database-design` — OPERACIONES + COMERCIAL (6 entities, ~6 min)
| ID | Task | Campos | Est. | Status |
|----|------|--------|------|--------|
| F1-20 | `incident.entity.ts` | 36 | 2m | [x] |
| F1-21 | `review.entity.ts` | 21 | 1m | [x] |
| F1-22 | `inventory-count.entity.ts` | 19 | 1m | [x] |
| F1-23 | `sales-target.entity.ts` | 15 | 1m | [x] |
| F1-24 | `mkp-commission.entity.ts` | 7 | 1m | [x] |
| F1-25 | `sales-channel.entity.ts` | 7 | 1m | [x] |

**Subagente 4** — Skill: `/database-design` — PRODUCTO + RRHH + SISTEMA (9 entities, ~10 min)
| ID | Task | Campos | Est. | Status |
|----|------|--------|------|--------|
| F1-26 | `sku-master.entity.ts` | 28 | 2m | [x] |
| F1-27 | `category.entity.ts` | 5 | 1m | [x] |
| F1-28 | `pricing-rule.entity.ts` | 20 | 1m | [x] |
| F1-29 | `employee.entity.ts` | 14 | 1m | [x] |
| F1-30 | `attendance-log.entity.ts` | 14 | 1m | [x] |
| F1-31 | `legal-entity.entity.ts` | 7 | 1m | [x] |
| F1-32 | `audit-log.entity.ts` | 11 | 1m | [x] |
| F1-33 | `payment-request.entity.ts` | 29 | 1m | [x] |
| F1-34 | `stock-request.entity.ts` | 18 | 1m | [x] |

### Post-merge (Claude Code directo, ~5 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F1-35 | Registrar 34 entities en TypeOrmModule.forRoot() en app.module.ts | 3m | [x] |
| F1-36 | `npm run build` → 0 errores | 2m | [x] |

### Checkpoint Fase 1
```
/bucle-agentico verificar:
  □ npm run build → 0 errores
  □ 34 entity files existen en modules/*/entities/
  □ Todas registradas en app.module.ts
  □ FKs con @ManyToOne/@OneToMany correctos (28 relaciones)
  □ Enums importados desde shared/enums/
```

### GATE 1 — Codex PM Review
```bash
/codex-partner "Review these 5 TypeORM entities for PostgreSQL 18 (schema erp).
Check: FK decorators, enum usage, GENERATED columns (order_number, tracking_code),
nullable vs NOT NULL, index decorators. Entities: order, order_item, purchase,
tracking, dispatch. 5 bullet points max."
```
- [ ] **F1-GATE** Codex aprueba → avanzar a Fase 2

**Fase 1: 36 tasks | ~30 min | 4 subagentes + 1 gate**

---

## FASE 2: MÓDULOS CRUD + STATE MACHINES
**Tiempo estimado:** ~120 min (4 olas secuenciales, subagentes paralelos dentro de cada ola)
**Validación:** Cada módulo: npm run build + endpoint responde en Swagger

### OLA 2A — Módulos sin dependencias (4 subagentes paralelos, ~25 min)

**Subagente 1** — Skill: `/senior-backend` — clients + addresses (~15 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F2-01 | clients module + service + controller completo | 5m | [x] |
| F2-02 | CreateClientDto, UpdateClientDto, QueryClientDto con validaciones | 3m | [x] |
| F2-03 | 6 endpoints: CRUD + /clients/:id/orders + /clients/:id/addresses | 5m | [x] |
| F2-04 | addresses module + service + controller | 3m | [x] |
| F2-05 | CreateAddressDto, UpdateAddressDto | 2m | [x] |
| F2-06 | 3 endpoints: POST, PATCH, DELETE | 2m | [x] |

**Subagente 2** — Skill: `/senior-backend` — legal_entities + audit_log + seeds (~10 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F2-07 | legal-entities module (read-only + seed endpoint) | 3m | [x] |
| F2-08 | Seed runner: LUKEAR, SALTALTO, OLIND, BENGA con bank_accounts JSON | 3m | [x] |
| F2-09 | audit-log module + service (write-only, inmutable) | 3m | [x] |
| F2-10 | CreateAuditLogDto, QueryAuditLogDto | 2m | [x] |

**Subagente 3** — Skill: `/senior-backend` — shipments + warehouse_receipts + consignees (~15 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F2-11 | shipments module + service + controller + shipment state machine | 5m | [x] |
| F2-12 | CreateShipmentDto, QueryShipmentDto, TransitionShipmentStatusDto | 3m | [x] |
| F2-13 | 3 endpoints: GET, POST, PATCH status | 3m | [x] |
| F2-14 | warehouse-receipts module + CRUD completo | 4m | [x] |
| F2-15 | consignees module + CRUD + validación DNI 8 dígitos + usage_count | 5m | [x] |

**Subagente 4** — Skill: `/senior-backend` — payments (~10 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F2-16 | payments module + service + controller | 4m | [x] |
| F2-17 | CreatePaymentDto, ValidatePaymentDto, RejectPaymentDto | 3m | [x] |
| F2-18 | 3 endpoints: POST /orders/:id/payments, PATCH validate, PATCH reject | 4m | [x] |
| F2-19 | Lógica admin-only con @Roles('admin') | 2m | [x] |

### OLA 2B — Orders core (2 subagentes paralelos, depende de 2A, ~35 min)

**Subagente 5** — Skill: `/senior-backend` + `/database-design` — orders + order_items (~25 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F2-20 | orders module + service + controller | 5m | [x] |
| F2-21 | CreateOrderDto (nested items array), UpdateOrderDto, QueryOrderDto | 5m | [x] |
| F2-22 | ConfirmOrderDto, CancelOrderDto (con cancellation_reason) | 2m | [x] |
| F2-23 | 6 endpoints: CRUD + confirm + cancel | 5m | [x] |
| F2-24 | Transacción atómica: crear orden + items | 4m | [x] |
| F2-25 | Auto-cálculo: order_status = estado más atrasado de items | 3m | [x] |
| F2-26 | order-items module + service + controller | 4m | [x] |
| F2-27 | CreateOrderItemDto, UpdateOrderItemDto, TransitionStatusDto | 3m | [x] |
| F2-28 | 3 endpoints: POST items, PATCH item, PATCH status | 4m | [x] |
| F2-29 | PATCH status: validateTransition() + lógica Internacional/Stock/COD + previous_state | 5m | [x] |

**Subagente 6** — Skill: `/senior-backend` — purchases (~15 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F2-30 | purchases module + service + controller | 4m | [x] |
| F2-31 | CreatePurchaseDto, UpdatePurchaseDto, TransitionPurchaseStatusDto | 3m | [x] |
| F2-32 | 3 endpoints: POST, PATCH, PATCH status | 4m | [x] |
| F2-33 | Propagación en transacción: purchase_status → order_item.status | 5m | [x] |

### OLA 2C — Tracking + Dispatch (3 subagentes paralelos, depende de 2B, ~30 min)

**Subagente 7** — Skill: `/senior-backend` — trackings (~15 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F2-34 | trackings module + service + controller | 4m | [x] |
| F2-35 | CreateTrackingDto, TransitionTrackingStatusDto | 3m | [x] |
| F2-36 | 2 endpoints: POST, PATCH status | 3m | [x] |
| F2-37 | Propagación: tracking_status → order_item.status (transacción) | 5m | [x] |

**Subagente 8** — Skill: `/senior-backend` — dispatches + dispatch_items (~20 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F2-38 | dispatches module + service + controller + state machine | 5m | [x] |
| F2-39 | CreateDispatchDto, TransitionDispatchStatusDto | 2m | [x] |
| F2-40 | 2 endpoints: POST, PATCH status | 3m | [x] |
| F2-41 | dispatch-items service + CreateDispatchItemDto | 3m | [x] |
| F2-42 | Endpoint: POST /dispatches/:id/items | 2m | [x] |
| F2-43 | Validación: SUM(qty_dispatched) per item <= order_item.quantity | 3m | [x] |
| F2-44 | Propagación: dispatch_status → order_item.status | 4m | [x] |
| F2-45 | Validación COD: En ruta → Completado requiere cobro | 2m | [x] |

**Subagente 9** — Skill: `/senior-backend` — invoices + incidents (~15 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F2-46 | invoices module + service + controller | 4m | [x] |
| F2-47 | CreateInvoiceDto, QueryInvoiceDto | 3m | [x] |
| F2-48 | 2 endpoints: GET (filtros), POST | 3m | [x] |
| F2-49 | Cálculo márgenes brutos: revenue - costs | 3m | [x] |
| F2-50 | incidents module + service + controller + CRUD | 4m | [x] |
| F2-51 | CreateIncidentDto, UpdateIncidentDto | 2m | [x] |

### OLA 2D — Vista maestra + utilidades (Claude Code directo, depende de 2C, ~15 min)

**Skill:** `/postgres-best-practices` + `/senior-backend`
| ID | Task | Est. | Status |
|----|------|------|--------|
| F2-52 | GET /master-operations — query v_master_operations con JOINs + paginación + filtros | 8m | [x] |
| F2-53 | `shared/utils/exchange-rate.ts` — USD↔PEN point-in-time | 2m | [x] |
| F2-54 | Validación pago → transicionar item: Validación de Pago → Pendiente Compra/Almacén Nacional | 5m | [x] |

### Checkpoint Fase 2
```
/bucle-agentico verificar:
  □ npm run build → 0 errores
  □ Swagger muestra TODOS los endpoints (~35)
  □ POST /orders crea orden + items en transacción
  □ PATCH /order-items/:id/status valida transiciones
  □ Propagación funciona: purchase→item, tracking→item, dispatch→item
  □ v_master_operations responde con datos
```

### GATE 2 — Codex PM Review
```bash
/codex-partner "Review this NestJS ERP business logic:
1. Order creation with transactional writes (order + items atomically)
2. State machine: 20 states, validateTransition(), Internacional vs Stock vs COD paths
3. Cross-table propagation: purchase→item, tracking→item, dispatch→item
4. COD validation at dispatch completion
Check: race conditions, atomicity, invalid state transitions, missing validations."
```
- [ ] **F2-GATE** Codex aprueba → avanzar a Fase 3

**Fase 2: 54 tasks | ~120 min | 9 subagentes en 4 olas + 1 gate**

---

## FASE 3: TESTING + HARDENING
**Tiempo estimado:** ~60 min (3 subagentes paralelos)
**Validación:** Tests pasan, build limpio, no N+1

### 3 subagentes simultáneos

**Subagente 10** — Skill: `/testing` — Unit Tests (~25 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F3-01 | Tests state-machine.ts: 27 transiciones válidas + inválidas | 5m | [x] |
| F3-02 | Tests clients.service: CRUD + unique constraint | 3m | [x] |
| F3-03 | Tests orders.service: crear con transacción, confirm, cancel | 5m | [x] |
| F3-04 | Tests order-items.service: transiciones Internacional/Stock/COD | 5m | [x] |
| F3-05 | Tests propagación: purchase→item, tracking→item, dispatch→item | 5m | [x] |
| F3-06 | Tests payments: validate, reject, admin-only | 3m | [x] |
| F3-07 | Tests dispatch quantity: no despachar más de lo que hay | 3m | [x] |

**Subagente 11** — Skill: `/testing` — Integration Tests E2E (~25 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F3-08 | E2E: Flujo Internacional completo (create→buy→track→ship→dispatch→complete) | 5m | [x] |
| F3-09 | E2E: Flujo Stock (create→validate pay→Almacén Nacional→dispatch→complete) | 4m | [x] |
| F3-10 | E2E: Flujo COD (create sin validación→dispatch→cobrar→complete) | 4m | [x] |
| F3-11 | E2E: Cancelación desde cada punto del flujo | 3m | [x] |
| F3-12 | E2E: Observación (entrar, volver al previous_state) | 3m | [x] |
| F3-13 | E2E: Despacho parcial (3 items, despachar 2+1) | 3m | [x] |
| F3-14 | E2E: Recompra (comprar→falla→recomprar→continuar) | 3m | [x] |

**Subagente 12** — Skill: `/simplify` + `/code-reviewer` — Hardening (~20 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F3-15 | Auditar N+1 queries en endpoints con relations | 5m | [x] |
| F3-16 | Pagination obligatoria (max 100) en todos los GET | 3m | [x] |
| F3-17 | HttpExceptionFilter: mapear todas las business exceptions | 3m | [x] |
| F3-18 | Structured logging con request ID | 3m | [x] |
| F3-19 | audit_log automático en mutaciones: orders, payments, status changes | 5m | [x] |
| F3-20 | `/simplify` review: encontrar código duplicado, mejorar | 5m | [x] |

### Checkpoint Fase 3
```
/bucle-agentico verificar:
  □ npm run test → TODOS pasan
  □ npm run build → 0 errores
  □ 7 unit test suites + 7 E2E tests
  □ No N+1 queries
  □ Pagination en todos los GET
  □ Logging con request ID
```

### GATE 3 — Codex PM Review
```bash
/codex-partner "Review test coverage for 34-table ERP with 20-state machine:
- 7 unit test suites (state machine, CRUD, propagation)
- 7 E2E tests (Internacional, Stock, COD, cancel, observación, parcial, recompra)
What edge cases are MISSING? What could break in production? 5 points max."
```
- [ ] **F3-GATE** Codex aprueba → avanzar a Fase 4

**Fase 3: 20 tasks | ~60 min | 3 subagentes + 1 gate**

---

## FASE 4: DEPLOY + VALIDACIÓN DE DATOS
**Tiempo estimado:** ~30 min (2 subagentes paralelos)

### 2 subagentes simultáneos

**Subagente 13** — Skill: `/senior-backend` — Deployment (~15 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F4-01 | `.github/workflows/deploy.yml` — test → build → deploy | 5m | [x] |
| F4-02 | `ecosystem.config.js` PM2 cluster mode | 3m | [x] |
| F4-03 | `.env.production` template | 1m | [x] |
| F4-04 | Runbook: restart, logs, debug, rollback | 3m | [x] |
| F4-05 | Deploy script para UAT droplet | 3m | [x] |

**Subagente 14** — Skill: `/postgres-best-practices` — Data Validation (~15 min)
| ID | Task | Est. | Status |
|----|------|------|--------|
| F4-06 | Script: row counts migrados vs esperados (clients 19K, orders 25K, items 31K) | 3m | [x] |
| F4-07 | Script: integridad referencial (28 FKs apuntan a registros reales) | 3m | [x] |
| F4-08 | Script: estados válidos según state machine (ningún item en estado imposible) | 3m | [x] |
| F4-09 | Script: GENERATED columns correctos (order_number, tracking_code) | 2m | [x] |
| F4-10 | Swagger completo: todos los endpoints con ejemplos | 5m | [x] |

### Checkpoint Fase 4
```
/bucle-agentico verificar:
  □ CI/CD pipeline funciona
  □ PM2 config listo
  □ Data validation scripts pasan
  □ Swagger con documentación completa
```

### GATE 4 — Codex Final Review (Security + Production Readiness)
```bash
/codex-partner "FINAL security review before production deploy:
1. SQL injection vectors in TypeORM queries
2. Auth bypass: missing @UseGuards or @Roles
3. Input validation: missing class-validator decorators on DTOs
4. Error leaking: stack traces exposed in responses
5. Rate limiting: missing on public endpoints
Red flags only. Yes/No for each category."
```
- [ ] **F4-GATE** Codex aprueba → MVP COMPLETO

**Fase 4: 10 tasks | ~30 min | 2 subagentes + 1 gate**

---

## RESUMEN TOTAL

```
FASE 0 ── Scaffold ──────── 25 tasks ─── ~45 min ─── 3 subagentes
  │ Gate 0: Codex review arquitectura
  ▼
FASE 1 ── 34 Entities ───── 36 tasks ─── ~30 min ─── 4 subagentes
  │ Gate 1: Codex review entities
  ▼
FASE 2 ── Módulos CRUD ──── 54 tasks ─── ~120 min ── 9 subagentes (4 olas)
  │ Gate 2: Codex review business logic
  ▼
FASE 3 ── Testing ────────── 20 tasks ─── ~60 min ─── 3 subagentes
  │ Gate 3: Codex review coverage
  ▼
FASE 4 ── Deploy ─────────── 10 tasks ─── ~30 min ─── 2 subagentes
  │ Gate 4: Codex security review
  ▼
  ✅ MVP COMPLETO
```

| Métrica | Valor |
|---------|-------|
| **Tasks totales MVP** | 145 |
| **Subagentes únicos** | 14 |
| **Gates Codex** | 5 |
| **Tiempo estimado total** | ~4h 45min |
| **Entities** | 34 |
| **Endpoints API** | ~35 |
| **Enums** | 44 |
| **State machines** | 6 |
| **Unit test suites** | 7 |
| **E2E test flows** | 7 |

### Flujo automático entre fases

```
/bucle-agentico LOOP:
  1. Leer TASKS.md → identificar fase actual (primera sin completar)
  2. Ejecutar batch con subagentes asignados
  3. Verificar: npm run build
  4. Si falla → /debug-error → fix → re-verificar (max 3 intentos)
  5. Si pasa → /codex-partner Gate review
  6. Si Codex OK → marcar [x], commit, siguiente fase
  7. Si Codex encuentra issues → fix → re-Gate
  8. Repetir hasta FASE 4 GATE aprobada
```

---

## FASE 5 (BAJO DEMANDA): Módulos Secundarios

> Se ejecutan cuando el negocio lo requiera. Cada bloque es independiente.
> Cada uno usa 1 subagente con skill `/senior-backend` + 1 Gate Codex.

| Bloque | Entities | Endpoints | Est. |
|--------|----------|-----------|------|
| A: Producto | sku_master, categories, pricing_rules | ~10 | ~30m |
| B: Financiero Avanzado | cashflow, reconciliations, credit_cards, settlements, customs | ~15 | ~45m |
| C: Logística Extra | traveler_payments | ~4 | ~10m |
| D: Operaciones | reviews, inventory_counts | ~8 | ~20m |
| E: Comercial | sales_targets, mkp_commissions, sales_channels | ~10 | ~20m |
| F: RRHH | employees, attendance_logs | ~8 | ~15m |
| G: Sistema | payment_requests, stock_requests | ~8 | ~15m |
| H: Integraciones | Shopify, SUNAT, N8n, DO Spaces, DeepSeek, Brevo | ~12 | ~90m |
| I: KPIs | fulfillment time, pipeline, margins, incidents | ~5 | ~20m |

---

*Task board v3 para Claude Code con subagentes.*
*Cada task completada marcar [x]. /bucle-agentico gestiona el ciclo automático.*
