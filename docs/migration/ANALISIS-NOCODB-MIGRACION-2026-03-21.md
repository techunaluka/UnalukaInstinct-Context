# ANALISIS PROFUNDO: Migración NocoDB — Unaluka Flow

**Fecha:** 2026-03-21
**Fuente:** Transcript reunión interna (103 min) + Inspección directa NocoDB via API
**Autor:** Operations & System Architect Analysis
**Base:** Unaluka Flow (podmxx7udodcg7b) — Creada 2025-11-06

---

## TABLA DE CONTENIDOS

1. [Inventario Actual de la Base de Datos](#1-inventario-actual)
2. [Radiografía de Cada Tabla Crítica](#2-radiografia-tablas)
3. [Diagnóstico de Calidad de Datos](#3-diagnostico-calidad)
4. [Mapeo del Flujo Real vs Sistema](#4-flujo-real-vs-sistema)
5. [Diagnóstico de Problemas (Clasificados)](#5-diagnostico-problemas)
6. [Errores de Arquitectura](#6-errores-arquitectura)
7. [Análisis de Errores de Modelado (Cati)](#7-errores-modelado)
8. [Propuesta de Estructura Ideal](#8-propuesta-estructura)
9. [Lógica de Negocio y Estados](#9-logica-negocio)
10. [Plan de Migración Frontend (NocoDB como Backend)](#10-plan-migracion-frontend)
11. [Recomendaciones Accionables](#11-recomendaciones)

---

## 1. INVENTARIO ACTUAL

### 1.1 Visión General

La base "Unaluka Flow" contiene **39 tablas**. Solo **6 son operativas críticas**, el resto son auxiliares, de referencia o abandonadas.

### 1.2 Tablas y Volúmenes (datos reales via API)

| # | Tabla | Icon | Records | Campos | Views | Rol |
|---|-------|------|---------|--------|-------|-----|
| 1 | **ERP - Items Status** | 📌 | **31,000** | **181** | **39** | MONOLITO PRINCIPAL — venta+compra+seguimiento+embarque+almacén |
| 2 | **ERP - Item Seguimiento** | 🔍 | **30,833** | 55 | 6 | Nueva tabla de seguimiento (creada 18-mar-2026) |
| 3 | **ERP - Ordenes** | 📈 | **24,920** | 87 | 21 | Pedidos + post-venta + despacho (mezclados) |
| 4 | **ERP - Clientes** | 👤 | **19,512** | 12 | 1 | Clientes — bien diseñada |
| 5 | **ERP - Direcciones** | 🗺️ | **7,059** | 15 | 1 | Direcciones — bien diseñada |
| 6 | **ERP - Pagos** | 💸 | **397** | 20 | 3 | Pagos — subutilizada |
| 7 | **Compra** | 🛍️ | **167** | 47 | 8 | Tabla de compras — ABANDONADA (167 de 31k) |
| 8 | **Embarque** | 🛥️ | **106** | ? | ? | Embarques — apenas usada |
| 9 | **Despacho** | 🚚 | **88** | 40 | 5 | Despachos — apenas usada |
| 10 | **Post Venta** | 👥 | **86** | 33 | 5 | Post-venta — apenas usada |
| 11 | **Almacén Nacional** | 📦 | **87** | ? | ? | Almacén — apenas usada |
| 12 | Compra Stock | 🛍️ | ? | ? | ? | Compras de stock |
| 13 | Seguimiento Stock | 🔍 | ? | ? | ? | Seguimiento de stock |
| 14 | Producto | 🧮 | ? | ? | ? | Catálogo |
| 15 | ERP - Inventario | 📦 | ? | ? | ? | Inventario |
| 16+ | 24 tablas más | — | — | — | — | Auxiliares/maestras/sistema |

### 1.3 El Problema en Números

```
Items Status:     31,000 registros × 181 campos = ~5.6M celdas
Item Seguimiento: 30,833 registros × 55 campos  = ~1.7M celdas
Órdenes:          24,920 registros × 87 campos  = ~2.2M celdas
                                          TOTAL ≈ 9.5M celdas en 3 tablas

Tabla "Compra" dedicada:  167 registros (0.5% de lo que debería)
Tabla "Despacho" dedicada: 88 registros (0.4% de lo que debería)
```

**Item Seguimiento tiene 30,833 registros vs Items Status 31,000** — es prácticamente una copia 1:1, NO la relación 1:N que debería ser (1 ítem → N seguimientos/trackings).

---

## 2. RADIOGRAFIA DE CADA TABLA CRITICA

### 2.1 ERP - Items Status (muuqd9kbmfj9pc9) — EL MONOLITO

**181 campos. 39 vistas. 31,000 registros.**

Esta tabla es el corazón y el problema. Contiene datos de **6 procesos diferentes** en una sola fila:

#### Campos de VENTA (datos del pedido original)
| Campo | Tipo | Observación |
|-------|------|-------------|
| Order ID | Text | ID de orden |
| Producto | Text | Nombre del producto |
| Cantidad | Number | |
| Venta S/ | Decimal | Monto de venta |
| SKU | Text | SKU del producto |
| Vendedor | Text | |
| Canal de Venta | Text | |
| Tipo de Venta | Formula | Stock vs Internacional |
| Tipo de Compra | Select | Local/Internacional/Stock |
| Empresa | Text | |
| Razón Social | Text | |
| Cancelado | MultiSelect | Activo/Cancelado |
| VIP | Checkbox | |
| ... | ... | ~30 campos más de venta |

#### Campos de COMPRA (prefijo 📌 = "compras")
| Campo | Tipo | Observación |
|-------|------|-------------|
| 📌Comprador | Select | UL12, UL9, UL4, etc. |
| 📌$ Costo Unitario Producto | Currency | |
| 📌Taxes $ | Currency | |
| 📌Shipping $ | Currency | |
| 📌Costos Extra USA $ | Currency | |
| 📌Descuento/Cupón/Puntos $ | Currency | |
| 📌Factura de Compra | Text | Número de factura |
| 📌Link de Compra | URL | |
| 📌Email Compra | Select | 10 emails diferentes |
| 📌Tarjeta de Compra | Select | 30 tarjetas diferentes |
| 📌Tienda de Compra | Select | Amazon, Falabella, etc. |
| 📌País de Compra | Text | |
| 📌Motivo On Hold | Select | |
| 📌Monto Sobrecosto | Currency | |
| Tracking Compra | Text | Tracking del proveedor |
| Código de Compra | Text | Código de referencia |
| ... | ... | ~25 campos más de compra |

#### Campos de SEGUIMIENTO/EMBARQUE
| Campo | Tipo | Observación |
|-------|------|-------------|
| Estado de Embarque | Select | 4 estados |
| Estado Almacén Nacional | Select | 5 estados |
| Tracking | Text | Tracking internacional |
| Reference code | Text | |
| WH | Text | Warehouse code |
| Código de Barras | Text | **CONTAMINADO con SKUs** |
| Grupo Embarque | Number | |
| Cantidad Embarque | Number | |
| Costo Embarque | Decimal | |
| ... | ... | ~15 campos más |

#### Campos de ESTADO GENERAL
| Campo | Tipo | Observación |
|-------|------|-------------|
| Estado General del Pedido | Select | 17 estados posibles |
| Estado Compra | Select | 6 estados |
| Estado Pedido | Select | 11 estados |
| ... | | |

#### Campos DUPLICADOS entre tablas (denormalizados manualmente)
| Campo en Items Status | Existe también en | Sincronización |
|-----------------------|-------------------|---------------|
| Estado General del Pedido | Item Seguimiento, Órdenes | Bot manual de Ernesto |
| Código de Barras | Item Seguimiento | No sincronizado |
| Tracking Compra | Item Seguimiento | No sincronizado |
| Canal de Venta | Órdenes | No sincronizado |
| Vendedor | Órdenes | No sincronizado |

**Campos "basura" detectados:**
- `prueba` (Checkbox) — campo de prueba dejado en producción
- `Temporal` (Checkbox) — sin propósito claro
- `Analisis` (Checkbox) — sin propósito claro
- `Sheet Status Cód Compra` / `Sheet Status Núm Ped` / `Estado Sheet Status` — residuos de la migración desde Google Sheets
- `Filtro Recepción / Creación` (Text) — valor estático para filtros manuales
- `Detalle Formula(Compras)` (Text) — campo calculado hardcodeado como texto
- `Factura Modificada` (Text) — campo sin contexto

### 2.2 ERP - Item Seguimiento (m8nrtz74eu5v3hh)

**55 campos. 30,833 registros. Creada el 18 de marzo 2026.**

Relación con Items Status: `bt` (belongs-to) → **1:1**, pero debería ser **N:1** (muchos seguimientos por ítem).

**Problema fundamental:** Esta tabla fue creada como copia de Items Status, no como tabla de tracking independiente.

**Campos clave:**
- `ERP - Items Status` → FK a Items Status (relación bt = belongs-to)
- `Código Seguimiento` → Formula: `CONCAT("IMP" + (1000000 + {Id}))` — ID propio
- `Estado de Seguimiento` → 6 estados: Pendiente Compra → Comprado → Pendiente Recompra → Recomprado → Compra Validada → Almacén Extranjero
- `Estado de Embarque` → 4 estados: Pendiente → En tránsito → Detenciones → Por Recepcionar
- `Estado Almacén Nacional` → 5 estados: Por Recepcionar → Recepcionado → Revisión → Pendiente Odoo → Subido a Odoo
- `Estado General del Pedido` → 17 estados (DUPLICADO de Items Status — no sincronizado)
- `Factura de Compra`, `Tracking Compra`, `Código de Barras` → Datos de compra DUPLICADOS

**72 tarjetas de compra** como SingleSelect choices — evidencia de que tarjetas de crédito se manejan como campo de texto libre, no normalizado.

### 2.3 ERP - Ordenes (m5hxs90ntkesz7p)

**87 campos. 24,920 registros. 21 vistas.**

**Relaciones:**
- `Items` → Links (hm) a Items Status — 1 orden tiene N ítems ✓
- `ERP - Clientes` → bt (belongs-to) — 1 orden pertenece a 1 cliente ✓
- `ERP - Direcciones` → bt — 1 orden tiene 1 dirección ✓
- `ERP - Pagos` → bt — 1 orden tiene 1 pago ✓
- `Post Venta` → oo (one-to-one) — 1 orden tiene 1 post-venta ✓
- `Canal de Ventas` → mm (many-to-many) — sobrecomplejo para un campo
- `Facturacións` → mm — sobrecomplejo

**Campos denormalizados (copiados de otras tablas por bots):**
```
Items Productos        (Text) — copiado de Items Status
Items Código de Compra (Text) — copiado de Items Status
Items Venta            (Decimal) — copiado de Items Status
Items SKUs             (Text) — copiado de Items Status
Items Cantidad         (Number) — copiado de Items Status
Items Códigos de barra (Text) — copiado de Items Status
Estados Generales Pedido (Text) — copiado de Items Status
Cliente apellidos      (Text) — copiado de Clientes
Cliente nombres        (Text) — copiado de Clientes
Cliente teléfono       (Text) — copiado de Clientes
Cliente nombre completo(Text) — copiado de Clientes
Cliente correo         (Text) — copiado de Clientes
Cliente documento      (Text) — copiado de Clientes
DIR Dirección          (Text) — copiado de Direcciones
DIR Provincia          (Text) — copiado de Direcciones
DIR Departamento       (Text) — copiado de Direcciones
DIR Distrito           (Text) — copiado de Direcciones
```

**17 campos son copias textuales** de otras tablas, mantenidos por bots porque los lookups/rollups de NocoDB son demasiado lentos.

**Campos de Post-Venta incrustados en Órdenes:**
- Estado Post Venta, Fecha Listo para Entrega, Motivo Observación, Pago PV, Acciones Desplegadas, Coordenadas PV, Referencia PV, Fecha En Coordinación PV, Fecha de Despacho PV

**Campos de Despacho incrustados en Órdenes:**
- Estado de Despacho, Courier Nacional, Tracking Despacho, COD_ENVÍO, Peso Despacho, Valor del Envío, Foto de la Entrega, Foto antes de Salida, Etiqueta, Etiqueta Generada, Fecha En Ruta, Fecha Completado, Fecha Entrega al Cliente, etc.

**Conclusión:** Órdenes es otro monolito que mezcla pedido + post-venta + despacho + facturación.

### 2.4 Tabla Compra (moevop6rglwr6jh) — ABANDONADA

**47 campos. Solo 167 registros.**

Esta tabla fue creada correctamente con los campos apropiados para compras, pero **fue abandonada** cuando se decidió meter las compras dentro de Items Status.

**Tiene:**
- Estado_Compra con estados correctos
- Tracking, Factura, Tienda, Tarjeta, Email
- Costos desglosados (Producto, Taxes, Shipping, Extras, Descuentos)
- Fórmulas de Costo Total, Demora, Prioridad
- FK a Embarque (1:1)
- Campo `Código de Compra` = Formula que lee de `STATUS` (?)

**Es la base correcta para una tabla de compras**, pero solo tiene 167 registros de 31,000 posibles.

### 2.5 Tabla Despacho (m4s1lj9m5zvew2g) — APENAS USADA

**40 campos. 88 registros.**

Se conecta a Post Venta (1:1) y a Direcciones (bt). Tiene estados correctos (Listo → Picking → En Ruta → Completado → Logística Inversa). Pero solo 88 de los miles de despachos están aquí — **el resto está incrustado en Órdenes**.

### 2.6 Tabla Post Venta (m1p063mzq62cv6q) — APENAS USADA

**33 campos. 86 registros.**

Se conecta a Órdenes (1:1), Clientes (bt), Despacho (1:1), Almacén Nacional (1:1). La cadena **Post Venta → Despacho → Direcciones** está bien modelada pero tiene solo 86 registros.

---

## 3. DIAGNOSTICO DE CALIDAD DE DATOS

### 3.1 Datos Duros (queries reales a NocoDB)

| Métrica | Valor | Severidad |
|---------|-------|-----------|
| Items sin División/Categoría | **24,110 de 31,000 (78%)** | CRITICO |
| Items en "Almacén Nacional" sin tracking NI factura | **52** | CRITICO |
| Items internacionales en "Almacén Nacional" con código de barras | **223** (sospechosos — pueden ser SKU como barcode) | CRITICO |
| Items activos no completados | **22,692** | INFO |
| Items en "Comprado" | **21,274** (69% del total — estado por defecto sospechoso) | ALTO |
| Items en "Pendiente Compra" | **422** | OK |
| Items en "Compra Confirmada" | **173** | OK |
| Items en "Almacén Extranjero" | **82** | OK |
| Items "En tránsito" | **44** | OK |
| Items en "Almacén Nacional" | **231** | REVISAR |
| Items "Completado" | **7,712** | OK |
| Tabla Compra vs Items Status | **167 vs 31,000** | CRITICO — tabla abandonada |
| Tabla Despacho vs Órdenes | **88 vs 24,920** | CRITICO — tabla abandonada |

### 3.2 Distribución de Estados (Items Status)

```
Comprado:              21,274  ██████████████████████████████████████ 68.6%
Completado:             7,712  ████████████ 24.9%
Pendiente Compra:         422  █ 1.4%
Almacén Nacional:         231  ░ 0.7%
Compra Confirmada:        173  ░ 0.6%
Almacén Extranjero:        82  ░ 0.3%
En tránsito:               44  ░ 0.1%
Otros:                  1,062  ██ 3.4%
```

**ALERTA: 21,274 items en estado "Comprado"** — es el 69% de la tabla. Esto es anómalo. Posibles causas:
1. Es el estado por defecto y nunca se actualizó
2. La migración desde Sheets asignó "Comprado" a registros sin estado
3. Los bots de sincronización no propagan el avance de estado

### 3.3 Muestra de Items Fantasma (Estado = "Almacén Nacional" sin tracking ni factura)

| ID | Producto | SKU | Barcode | Tipo |
|----|----------|-----|---------|------|
| 2313 | iPad Air 11" M4 256GB | B0GQVF4SV7 | **"false"** | Stock |
| 2374 | Owala FreeSip Water Bottle | UD00879 | 847280080939 | Internacional |
| 2419 | Lattafa The Kingdom EDP | UD01308 | 6290360598352 | Internacional |
| 2453 | Valentino Uomo Born In Roma | UG08229 | 3614272761469 | Internacional |
| 2458 | Lattafa Khamrah EDP | UG08391 | 6291108737194 | Internacional |

**Hallazgos:**
- ID 2313: Código de barras = `"false"` (string literal) — un boolean que se convirtió a texto
- IDs 2374-2458: Tienen códigos de barras reales (EAN-13), pero **no tienen factura ni tracking**. ¿Cómo llegaron a "Almacén Nacional" sin haber pasado por compra?
- Confirmado el reporte de Katy: operación está usando SKU/ASIN como código de barras, lo que falsifica el estado

---

## 4. FLUJO REAL vs SISTEMA

### 4.1 Flujo Real de la Operación

```
CLIENTE COMPRA (Web/Marketplace/Rappi/ML)
    │
    ▼
┌─────────────────────────────────────────────┐
│ VENTA: Ingresa orden al sistema             │
│ → Se crea en Órdenes (UP1000XXX)            │
│ → Se crean N ítems en Items Status          │
│ → Vendedor asignado                         │
│ → Tipo: Internacional | Stock | Local       │
└────────────┬──────────────┬─────────────────┘
             │              │
     INTERNACIONAL         STOCK
             │              │
             ▼              ▼
┌────────────────────┐  ┌──────────────────┐
│ COMPRA (Andrea)    │  │ Ya en almacén    │
│ → Busca producto   │  │ → Salta a Post   │
│ → Compra online    │  │   Venta          │
│ → Genera factura   │  └────────┬─────────┘
│ → Puede ser:       │           │
│   • 1 factura      │           │
│   • N facturas     │           │
│     (compra split) │           │
│ → Cada factura     │           │
│   genera M tracks  │           │
└────────┬───────────┘           │
         │                       │
         ▼                       │
┌────────────────────┐           │
│ SEGUIMIENTO (Cielo)│           │
│ → Por TRACKING     │           │
│ → Verifica llegada │           │
│   a warehouse USA  │           │
│ → Actualiza estado │           │
└────────┬───────────┘           │
         │                       │
         ▼                       │
┌────────────────────┐           │
│ EMBARQUE           │           │
│ → Agrupa trackings │           │
│   en valija        │           │
│ → Envía USA → PE   │           │
│ → Alexim o Viajero │           │
└────────┬───────────┘           │
         │                       │
         ▼                       │
┌────────────────────┐           │
│ ALMACEN NACIONAL   │◄──────────┘
│ → Recibe con       │
│   pistola barcode  │
│ → Verifica stock   │
│ → Sube a Odoo      │
└────────┬───────────┘
         │
         ▼
┌────────────────────┐
│ POST-VENTA         │
│ → Coordina entrega │
│ → Cobra restante   │
│ → Valida pago      │
└────────┬───────────┘
         │
         ▼
┌────────────────────┐
│ DESPACHO           │
│ → Picking & packing│
│ → Courier asignado │
│ → ENVIOS PARCIALES │
│   (no todo junto)  │
│ → Puede haber:     │
│   • Logística inv. │
│   • Incidencias    │
│   • Reagendamiento │
└────────┬───────────┘
         │
         ▼
    ENTREGA AL CLIENTE
```

### 4.2 Lo que el Sistema Actual NO Soporta

| Paso Real | Cómo se hace hoy | Problema |
|-----------|-------------------|----------|
| Compra split (1 item → N facturas) | Se duplica la FILA ENTERA en Items Status | Duplica datos de venta |
| N trackings por factura | Se mete en 1 celda o se ignora | Pierde trazabilidad |
| Envío parcial (despacho de algunos ítems) | No existe — despacho es todo o nada | No sabe qué se despachó |
| Logística inversa | Campo en Órdenes, no tabla propia | Sin seguimiento |
| Cambio de estado propagado | Bot manual de Ernesto | Se desincroniza |
| Recompra | Campo "Código Asociado Recompra" | Sin link real a nueva compra |
| Incidencia en compra | Campos sueltos en Items Status | Sin workflow |

---

## 5. DIAGNOSTICO DE PROBLEMAS (Clasificados)

### CRITICO (Bloquea operación)

| # | Problema | Evidencia | Impacto |
|---|----------|-----------|---------|
| C1 | **Tabla monolítica de 181 campos** mezcla 6 procesos | Items Status = venta+compra+seguimiento+embarque+almacén+estado | Imposible escalar, mantener o auditar |
| C2 | **21,274 items en "Comprado"** — estado anómalo al 69% | Query directa a NocoDB | Operación no sabe estado real de la mayoría de items |
| C3 | **52 items fantasma** en "Almacén Nacional" sin tracking ni factura | Query: estado=AlmacénNacional AND tracking=blank AND factura=blank | Riesgo de despachar producto que no existe |
| C4 | **24,110 items sin categoría/división** (78%) | Query: Divisiones=blank → 24,110 de 31,000 | Dashboard de ventas inservible |
| C5 | **Tablas dedicadas abandonadas**: Compra=167, Despacho=88 | Count queries | Diseño correcto existe pero no se usa |
| C6 | **3 tablas con estados desincronizados** | Transcript @17:31, @43:00 — confirmado por Katy | Operación trabaja con datos obsoletos |
| C7 | **Webhooks N8N rotos** por campo renombrado | Transcript @1:24 — "Tracking" → "Tracking Compra" | Automaciones no ejecutan |

### ALTO (Degrada operación)

| # | Problema | Evidencia | Impacto |
|---|----------|-----------|---------|
| A1 | **Item Seguimiento es copia 1:1** de Items Status (30,833 ≈ 31,000) | Counts reales | No es la tabla N:1 que necesitan |
| A2 | **17 campos denormalizados** en Órdenes (datos copiados como texto) | Schema analysis | Datos de cliente/items desactualizados |
| A3 | **Código de barras contaminado** con SKU, ASIN, y literal "false" | Sample query — ID 2313 tiene barcode="false" | Estados falsificados de almacén |
| A4 | **Tabla Compra tiene FK 1:1 con Embarque** en vez de N:1 | Schema: `Embarque` relation_type="oo" | Un embarque solo puede tener 1 compra |
| A5 | **223 items internacionales** en "Almacén Nacional" con barcode sospechoso | Query count | Requiere auditoría manual |

### MEDIO (Ineficiencia operativa)

| # | Problema | Evidencia | Impacto |
|---|----------|-----------|---------|
| M1 | **39 vistas** en Items Status | Schema | Carga lenta, confusión de usuarios |
| M2 | **72 tarjetas de crédito** como SingleSelect choices | Item Seguimiento schema | Sin normalizar |
| M3 | **Campos residuales** de migración Sheets | `Sheet Status *` campos | Ruido en la tabla |
| M4 | **Sin documentación** del modelo de datos | Transcript @38:39 "no la hemos hecho" | Nadie entiende la estructura |
| M5 | **Pagos con solo 397 registros** vs 24,920 órdenes | Count | 98% de órdenes sin pago registrado |

### BAJO (Deuda técnica)

| # | Problema | Evidencia | Impacto |
|---|----------|-----------|---------|
| B1 | Campos de prueba en producción (`prueba`, `Temporal`, `Analisis`) | Schema | Ruido |
| B2 | Inconsistencia en naming (📌 prefix, mezcla español/inglés) | Schema | Confusión |
| B3 | Fórmulas hardcodeadas como texto (`Detalle Formula`) | Schema | No se actualizan |
| B4 | Canal de Ventas como relación mm en Órdenes | Schema | Sobrecomplejo |

---

## 6. ERRORES DE ARQUITECTURA

### 6.1 Violación: Separación de Entidades (CRITICO)

**Estado actual:**
```
Items Status (1 tabla, 181 campos)
├── Datos de VENTA (~35 campos)
├── Datos de COMPRA (~25 campos, prefijo 📌)
├── Datos de SEGUIMIENTO (~10 campos)
├── Datos de EMBARQUE (~10 campos)
├── Datos de ALMACÉN (~5 campos)
├── Datos de ESTADO (~15 campos)
├── Datos RESIDUALES de Sheets (~5 campos)
├── Campos de PRUEBA (~3 campos)
├── Campos de FÓRMULA/CÁLCULO (~30 campos)
└── Campos DUPLICADOS de otras tablas (~15 campos)
```

**Cuando compras genera múltiples facturas:**
```
Item: 10 iPads ($Costo=$500, Vendedor=UL4, Canal=Web, etc.)
  ├── Factura 1: 5 iPads → Se DUPLICA la fila entera:
  │     10 iPads, $500, UL4, Web, ... + factura 1
  ├── Factura 2: 3 iPads → Se DUPLICA de nuevo:
  │     10 iPads, $500, UL4, Web, ... + factura 2
  └── Factura 3: 2 iPads → Se DUPLICA de nuevo:
        10 iPads, $500, UL4, Web, ... + factura 3

→ 3 filas con 181 campos cada una, 90% de datos repetidos
→ La venta de 10 iPads aparece 3 veces con S/500 cada vez
→ Dashboard suma $1500 en vez de $500
```

### 6.2 Violación: Normalización (CRITICO)

La tabla no cumple ni **1NF** (First Normal Form):
- Campo `Tracking` puede contener múltiples trackings en una celda
- Campo `Cancelado` es MultiSelect pero se usa como boolean
- Campos como `Código de Barras` contienen datos heterogéneos (EAN, ASIN, SKU, "false")

### 6.3 Violación: Integridad Referencial

No hay constraints que eviten:
- Marcar "Almacén Nacional" sin tener tracking ni factura
- Poner un SKU como código de barras
- Crear seguimientos sin compra previa
- Duplicar registros al split de compra

### 6.4 Violación: Trazabilidad

- Sin audit log de cambios de estado
- Estado se copia como texto estático entre tablas
- No se sabe QUIÉN ni CUÁNDO cambió un estado
- El bot de Ernesto es la única sincronización (manual, bajo demanda)

### 6.5 Violación: Escalabilidad

```
31,000 × 181 = 5.6M celdas en una tabla
+ 39 vistas con filtros diferentes
+ Fórmulas que referencian campos de lookup
+ Webhooks que escuchan cada cambio

→ NocoDB no fue diseñado para esto
→ Cualquier operación es lenta
→ Lookups y rollups fueron removidos por performance
→ Se reemplazaron con bots manuales que se desincronizan
```

---

## 7. ANALISIS DE ERRORES DE MODELADO (CATI)

### Error 1: Asumir unicidad de códigos de compra

> *"nosotros asumimos que, pues, era único el código de compra"* — Katy, @5:30

**Lo que no entendió:** En "Compras Internacionales" (Google Sheets), un código de compra se repite N veces por la cantidad de trackings. La relación es:
```
1 código de compra → N facturas → N×M trackings
```
Al asumir unicidad, la migración cruzó datos incorrectamente.

### Error 2: Juntar tablas para performance

> *"se demoraba bastante en la carga... juntamos ciertas tablas"* — Katy, @3:47

**Lo que no entendió:** El problema de performance es de la herramienta (NocoDB con lookups), no del modelo. La solución correcta era usar vistas SQL (como propuso Gianfranco después), no desnormalizar. El resultado: una tabla de 181 campos que es aún más lenta.

### Error 3: No entender envíos parciales

> *"posvende y despacho ejecutan a través de todo el pedido completo"* — Katy, @4:30

**Lo que no entendió:** Unaluka opera con envíos parciales. Un pedido de 5 ítems puede despacharse en 3 envíos diferentes. Al meter despacho en Órdenes como 1:1, se pierde la visibilidad de qué se despachó y qué no.

### Error 4: Crear tablas correctas y luego abandonarlas

Las tablas `Compra` (167 registros), `Despacho` (88), `Post Venta` (86), `Embarque` (106) y `Almacén Nacional` (87) **fueron diseñadas correctamente** como tablas independientes. Pero se abandonaron en favor del monolito, perdiendo todo el trabajo de modelado.

### Error 5: No documentar relaciones ni decisiones

> *"ustedes saben que yo soy fan de la documentación, pero ahí no la hemos hecho"* — Katy, @38:39

Sin diagrama ER, sin diccionario de datos, sin documentación de la migración. Nadie más puede entender ni mantener la estructura.

### Error 6: Copiar datos como texto en vez de usar relaciones

Los 17 campos denormalizados en Órdenes (Cliente nombres, Cliente teléfono, DIR Dirección, Items Productos, Estados Generales Pedido, etc.) son copias textuales que se actualizan por bot. Es el patrón de Google Sheets aplicado a una base de datos relacional.

### Contexto Atenuante

Guillermo (Tech Lead) reconoce que algunas decisiones fueron pragmáticas para no detener la operación: *"simplemente se tomó esa decisión porque tenía la operación acá"* (@54:00). El problema es que la deuda técnica se acumuló sin plan de resolución.

---

## 8. PROPUESTA DE ESTRUCTURA IDEAL

### 8.1 Modelo Entidad-Relación

```
                    ┌──────────────┐
                    │   CLIENTS    │
                    │  (19,512)    │
                    └──────┬───────┘
                           │ 1:N
                    ┌──────┴───────┐
                    │  ADDRESSES   │
                    │   (7,059)    │
                    └──────────────┘
                           │
              ┌────────────┼────────────┐
              │            │            │
       ┌──────┴───────┐   │     ┌──────┴───────┐
       │   ORDERS     │   │     │   PAYMENTS   │
       │  (~25,000)   │   │     │   (~25,000)  │
       └──────┬───────┘   │     └──────────────┘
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
       │  (~35,000)   │
       └──────────────┘
```

### 8.2 Definición de Tablas

#### ORDERS (Órdenes)
```
PROPOSITO: Cada pedido de un cliente. Unidad principal de negocio.
RECORDS ESTIMADOS: ~25,000

Campos:
  id                  PK AUTO
  order_number        VARCHAR UNIQUE    Formula: "UP" + (1000000 + id)
  client_id           FK → clients
  address_id          FK → addresses
  seller              ENUM              UL4, UL5, UL18, UL19, UL20, UL23, UL24, Bot
  sales_channel       VARCHAR           UL-WEB, UL-WEB-ST, AZ-WEB, etc.
  ad_channel          VARCHAR           Canal de publicidad
  company             VARCHAR           Empresa (Unaluka, Aztra, etc.)
  business_name       VARCHAR           Razón Social
  total               DECIMAL(10,2)     Total de venta S/
  shipping_payment    DECIMAL(10,2)     Pago de envío
  payment_type        ENUM              Parcial, Total
  payment_status      ENUM              Pendiente, Validado, Rechazado
  document_type       ENUM              Ticket, Ticket/Boleta, Ticket/Factura, Factura
  sale_type           COMPUTED          "Stock" si canal contiene "-ST", else "Internacional"
  order_status        ENUM              Activa, Cancelada, Completada
  vip                 BOOLEAN
  shopify_order       VARCHAR           ID de Shopify
  quotation           VARCHAR           Código de cotización
  notes               TEXT
  created_at          DATETIME
  completed_at        DATETIME          Fecha de finalización

RELACIONES:
  → 1:N ORDER_ITEMS (un pedido tiene N items)
  → 1:N DISPATCHES (un pedido tiene N despachos parciales)
  → 1:N PAYMENTS (un pedido puede tener N pagos)
  → N:1 CLIENTS
  → N:1 ADDRESSES

STATUS CALCULADO: = peor estado de todos sus order_items
```

#### ORDER_ITEMS (Items del Pedido)
```
PROPOSITO: Cada línea de producto. iPad×5 = 1 item con qty=5.
RECORDS ESTIMADOS: ~31,000

Campos:
  id                  PK AUTO
  order_id            FK → orders
  item_code           VARCHAR           Código interno (Order Line ID actual)
  reference_code      VARCHAR           Código de compra
  product_name        VARCHAR
  product_description TEXT
  sku                 VARCHAR
  sku_mkp             VARCHAR           SKU del marketplace
  quantity            INT
  unit_price_quoted   DECIMAL(10,2)     Costo unitario cotizado $
  total_quoted_usd    COMPUTED          unit_price × quantity
  sale_price_pen      DECIMAL(10,2)     Venta S/
  sale_price_unit_pen DECIMAL(10,2)     Venta unitaria S/
  exchange_rate       DECIMAL(5,2)      Tipo de cambio
  total_quoted_pen    COMPUTED          total_quoted_usd × exchange_rate
  link_product        URL               Link de cotización
  purchase_type       ENUM              Local, Internacional, Stock
  transport_type      ENUM              Courier, Viajero
  division            ENUM              Beauty, Tech, Lifestyle and Living
  category            VARCHAR
  category_2          VARCHAR
  category_3          VARCHAR
  category_4          VARCHAR
  brand               VARCHAR
  condition           ENUM              NUEVO, USADO, REFURBISH
  barcode             VARCHAR           Código de barras REAL (validado)
  product_allowed     ENUM              Restringido, No Restringido

  -- Estado
  status              ENUM              (ver sección 9)
  purchase_status     ENUM              Estados de compra

  -- Campos de control
  cancelled           BOOLEAN
  cancellation_reason ENUM
  vip                 BOOLEAN
  priority_purchase   BOOLEAN
  customer_deadline   DATE              Fecha límite cliente
  promised_days       INT               Días hábiles prometidos

  created_at          DATETIME

RELACIONES:
  → N:1 ORDERS
  → 1:N PURCHASES (un item tiene N compras/facturas)
  → Participa en DISPATCH_ITEMS
```

#### PURCHASES (Compras)
```
PROPOSITO: Cada compra/factura. Un item con qty=30 split en 3 facturas = 3 purchases.
RECORDS ESTIMADOS: ~35,000

Campos:
  id                  PK AUTO
  item_id             FK → order_items
  invoice_number      VARCHAR           Factura de compra
  purchase_link       URL               Link de compra
  store               VARCHAR           Amazon, Falabella, etc.
  email_account       VARCHAR           Email usado para comprar
  credit_card         VARCHAR           Últimos 4 dígitos
  country             VARCHAR           País de compra
  buyer               ENUM              UL12, UL9, UL4, UL3, etc.

  -- Costos
  quantity_purchased  INT               Cantidad en esta factura
  unit_cost_usd      DECIMAL(10,2)
  taxes_usd          DECIMAL(10,2)
  shipping_usd       DECIMAL(10,2)
  extra_costs_usd    DECIMAL(10,2)
  discount_usd       DECIMAL(10,2)
  total_cost_usd     COMPUTED           SUM de los anteriores
  exchange_rate      DECIMAL(5,2)
  total_cost_pen     COMPUTED           total_cost_usd × exchange_rate

  -- Estados
  purchase_status     ENUM              Pendiente, Comprado, Pendiente Recompra,
                                        Recomprado, Compra Validada, Almacén Extranjero

  -- On Hold
  on_hold             BOOLEAN
  on_hold_reason      ENUM
  on_hold_duration_hr DECIMAL
  overcost_amount     DECIMAL(10,2)
  overcost_reason     ENUM
  message_to_sales    TEXT

  -- Incidencia
  incident_type       ENUM
  incident_follow_up  ENUM              Pendiente, Proveedor Contactado, Reembolso, etc.

  -- Fechas
  purchased_at        DATETIME
  confirmed_at        DATETIME
  warehouse_foreign_at DATETIME
  repurchase_at       DATETIME
  purchase_deadline   COMPUTED          created_at + 2 days

  -- Recepción
  reception_type      ENUM              Courier Extranjero, Viajero
  guide               VARCHAR

  cancelled           BOOLEAN
  created_at          DATETIME

RELACIONES:
  → N:1 ORDER_ITEMS
  → 1:N TRACKINGS (una compra genera N trackings)

REGLA: SUM(quantity_purchased) para un item_id <= order_items.quantity
```

#### TRACKINGS (Seguimiento)
```
PROPOSITO: Cada código de tracking. Una factura puede generar N trackings.
RECORDS ESTIMADOS: ~50,000

Campos:
  id                  PK AUTO
  tracking_code       VARCHAR           Formula: "IMP" + (1000000 + id)
  purchase_id         FK → purchases
  tracking_number     VARCHAR           Número de tracking del proveedor
  tracking_invoice    VARCHAR           Tracking - Invoice
  carrier             VARCHAR

  -- Estado de seguimiento
  tracking_status     ENUM              Pendiente, En tránsito USA, Almacén Extranjero,
                                        Pendiente Embarque, En tránsito intl, Detenciones,
                                        Por Recepcionar, Recepcionado

  -- Warehouse
  warehouse_code      VARCHAR           WH code
  barcode_received    VARCHAR           Código de barras al recibir (REAL)

  -- Embarque
  shipment_id         FK → shipments (nullable)
  embarque_group      INT
  embarque_quantity   INT
  embarque_cost       DECIMAL

  -- Alexim
  alexim_tracking     VARCHAR           Tracking cruce Alexim
  alexim_register_date DATE

  -- Viajero
  traveler            VARCHAR
  scheduled_trip_date DATE
  traveler_logistics_cost DECIMAL

  -- Incidencia
  incident_type       ENUM              Producto Erróneo, Perdida/Robo, Estafa, etc.
  incident_status     ENUM              Pendiente, Proveedor Contactado, Reembolso, etc.
  incident_start_date DATETIME

  -- Almacén Nacional
  warehouse_national_status ENUM        Por Recepcionar, Recepcionado, Revisión,
                                        Pendiente Odoo, Subido a Odoo

  -- Fechas
  purchase_date       DATE
  estimated_arrival_usa DATE
  warehouse_usa_validated DATE
  shipment_date       DATE
  warehouse_national_date DATE
  delivery_date       DATE
  customs_red_channel_date DATE
  arrival_date        DATE
  dispatch_date       DATE
  detention_date      DATETIME
  odoo_uploaded_date  DATETIME

  -- Costos
  subtotal_usd       DECIMAL
  taxes_usd          DECIMAL
  shipping_usd       DECIMAL
  extra_costs_usd    DECIMAL
  discount_usd       DECIMAL
  total_usd          DECIMAL
  total_pen          DECIMAL
  exchange_rate      DECIMAL
  import_cost_usd    DECIMAL
  import_cost_pen    DECIMAL
  additional_lima    DECIMAL

  -- Peso/Vol
  weight_kg          DECIMAL
  volume             VARCHAR

  cancelled          BOOLEAN
  created_at         DATETIME

RELACIONES:
  → N:1 PURCHASES
  → N:1 SHIPMENTS (nullable — se asigna cuando se embarca)
```

#### SHIPMENTS (Embarques/Valijas)
```
PROPOSITO: Agrupación de trackings para envío internacional USA → Perú.
RECORDS ESTIMADOS: ~500

Campos:
  id                  PK AUTO
  shipment_code       VARCHAR UNIQUE
  consolidated_code   VARCHAR          Código consolidado
  transport_type      ENUM             Alexim, Viajero
  origin_country      VARCHAR
  departure_date      DATE
  arrival_date        DATE
  shipment_status     ENUM             Preparando, Embarcado, En tránsito,
                                       En aduana, Canal rojo, Recibido
  method              ENUM             Courier, Viajero, Cargo
  traveler_name       VARCHAR
  total_weight        DECIMAL
  total_cost          DECIMAL

  created_at          DATETIME

RELACIONES:
  → 1:N TRACKINGS (una valija contiene N trackings)
```

#### DISPATCHES (Despachos — Última Milla)
```
PROPOSITO: Cada envío parcial al cliente. Una orden puede tener N despachos.
RECORDS ESTIMADOS: ~25,000

Campos:
  id                  PK AUTO
  dispatch_code       VARCHAR UNIQUE    COD_ENVÍO
  order_id            FK → orders
  address_id          FK → addresses

  -- Estado
  dispatch_status     ENUM              Listo para entrega, Picking y Packing,
                                        En Ruta, Completado, Incidencias,
                                        Logística Inversa, Pendiente Recojo

  -- Courier
  courier             ENUM              Olva, Logis Pro, Uber Flash, Siman, Recojo
  courier_tracking    VARCHAR
  courier_ticket      VARCHAR
  courier_comment     VARCHAR
  courier_cost        DECIMAL
  olva_invoice        VARCHAR
  olva_cost           DECIMAL

  -- Envío
  shipping_value      DECIMAL
  weight              INT
  maps_link           URL
  label_generated     BOOLEAN
  label_attachment    ATTACHMENT
  packaging_type      ENUM              Paquete, Sobre
  delivery_type       ENUM              Domicilio, Recojo Unaluka, Contra Entrega, Agencia

  -- Fotos
  photo_before_send   ATTACHMENT
  photo_delivery      ATTACHMENT

  -- Fechas
  picking_date        DATETIME
  in_route_date       DATETIME
  completed_date      DATETIME
  customer_delivery_date DATE
  delivery_deadline   DATE
  incident_date       DATETIME
  inverse_logistics_date DATETIME

  -- Incidencia
  incident_type       ENUM              Robo, Pérdida, Reagendado, Sin Stock

  -- Validación
  culmination_validated BOOLEAN
  receiving_person    VARCHAR

  created_at          DATETIME

RELACIONES:
  → N:1 ORDERS
  → N:1 ADDRESSES
  → 1:N DISPATCH_ITEMS
```

#### DISPATCH_ITEMS (Items por Despacho)
```
PROPOSITO: Qué items/cantidad van en cada despacho parcial.
RECORDS ESTIMADOS: ~35,000

Campos:
  id                  PK AUTO
  dispatch_id         FK → dispatches
  item_id             FK → order_items
  quantity_dispatched INT

REGLA: SUM(quantity_dispatched) para un item_id <= order_items.quantity
```

#### PAYMENTS (Pagos) — Expandir la existente
```
PROPOSITO: Cada pago recibido del cliente.
RECORDS ESTIMADOS: ~25,000

Campos:
  id                  PK AUTO
  order_id            FK → orders
  payment_date        DATETIME
  amount              DECIMAL(10,2)
  currency            ENUM              PEN, USD
  method              VARCHAR           Yape, Transferencia, PayPal, etc.
  bank                VARCHAR
  operation_code      VARCHAR
  payment_type        ENUM              Pago Regular, Pago en 2 partes
  status              ENUM              Pendiente, Validado, Rechazado
  receipt_attachment  ATTACHMENT
  exchange_rate       DECIMAL

RELACIONES:
  → N:1 ORDERS
```

### 8.3 Relaciones Completas

```sql
-- CADENA PRINCIPAL
CLIENTS (1) ──< ORDERS (N) ──< ORDER_ITEMS (N) ──< PURCHASES (N) ──< TRACKINGS (N) >── SHIPMENTS (1)
    │                │
    │                ├──< DISPATCHES (N) ──< DISPATCH_ITEMS (N) ──> ORDER_ITEMS
    │                │
    │                └──< PAYMENTS (N)
    │
    └──< ADDRESSES (N) ──< ORDERS (via address_id)
                        ──< DISPATCHES (via address_id)
```

---

## 9. LOGICA DE NEGOCIO Y ESTADOS

### 9.1 Estados por Tabla

#### ORDER_ITEMS.status (Estado del ítem — EL ESTADO MAESTRO)
```
PENDING_PURCHASE        → Item creado, esperando compra
PURCHASED               → Compra realizada (al menos 1 purchase)
PURCHASE_CONFIRMED      → Compra validada por seguimiento
PENDING_REPURCHASE      → Necesita recompra
REPURCHASED             → Recompra realizada
WAREHOUSE_FOREIGN       → En almacén extranjero (USA)
IN_TRANSIT              → En tránsito internacional
IN_CUSTOMS              → En aduana
WAREHOUSE_NATIONAL      → Recibido en almacén Lima
PENDING_DISPATCH        → Listo para despachar
PARTIALLY_DISPATCHED    → Algunos envíos hechos, faltan más   ← NUEVO
DISPATCHED              → Todos los envíos completados
DELIVERED               → Entregado al cliente
RETURNED                → Devuelto
CANCELLED               → Cancelado
```

#### ORDERS.status (CALCULADO automáticamente)
```
= El estado MÁS ATRASADO de todos sus order_items:

Prioridad (menor = más atrasado):
 1. PENDING_PURCHASE
 2. PURCHASED
 3. PURCHASE_CONFIRMED
 4. PENDING_REPURCHASE / REPURCHASED
 5. WAREHOUSE_FOREIGN
 6. IN_TRANSIT
 7. IN_CUSTOMS
 8. WAREHOUSE_NATIONAL
 9. PENDING_DISPATCH
10. PARTIALLY_DISPATCHED
11. DISPATCHED
12. DELIVERED

Si TODOS los items son DELIVERED → orden = COMPLETED
Si ALGÚN item es CANCELLED y el resto DELIVERED → COMPLETED (con nota)
Si TODOS son CANCELLED → CANCELLED
```

### 9.2 Transiciones de Estado por Evento

```
┌─────────────────────────────────────────────────────────────────────┐
│                    FLUJO DE ESTADOS                                  │
├──────────────────────┬──────────────────┬───────────────────────────┤
│ EVENTO               │ QUIEN            │ TRANSICION                │
├──────────────────────┼──────────────────┼───────────────────────────┤
│ Orden ingresa (intl) │ Sistema/Ventas   │ → PENDING_PURCHASE        │
│ Orden ingresa (stock)│ Sistema/Ventas   │ → WAREHOUSE_NATIONAL      │
│ Compra creada        │ Andrea (Compras) │ → PURCHASED               │
│ Compra validada      │ Cielo (Seguim.)  │ → PURCHASE_CONFIRMED      │
│ Tracking asignado    │ Cielo            │ (tracking_status updates)  │
│ Llega a WH USA       │ Cielo            │ → WAREHOUSE_FOREIGN       │
│ Se embarca           │ Embarque         │ → IN_TRANSIT              │
│ En aduana            │ Embarque         │ → IN_CUSTOMS              │
│ Barcode escaneado    │ Almacén          │ → WAREHOUSE_NATIONAL      │
│ Post-venta coordina  │ Post-venta       │ → PENDING_DISPATCH        │
│ Primer envío parcial │ Despacho         │ → PARTIALLY_DISPATCHED    │
│ Último envío         │ Despacho         │ → DISPATCHED              │
│ Cliente confirma     │ Despacho         │ → DELIVERED               │
│ Devolución           │ Post-venta       │ → RETURNED                │
│ Cancelación          │ Ventas           │ → CANCELLED               │
│ Necesita recompra    │ Compras          │ → PENDING_REPURCHASE      │
│ Recompra hecha       │ Compras          │ → REPURCHASED             │
└──────────────────────┴──────────────────┴───────────────────────────┘
```

### 9.3 Reglas de Validación

```
ANTES de crear PURCHASE:
  - order_item debe existir y no estar CANCELLED
  - SUM(qty_purchased) + nueva_qty <= order_item.quantity

ANTES de marcar WAREHOUSE_NATIONAL:
  - barcode NO puede ser igual a SKU
  - barcode NO puede ser igual a ASIN
  - barcode NO puede ser "false" ni vacío
  - Debe tener al menos 1 tracking con status = received

ANTES de crear DISPATCH:
  - order debe tener al menos 1 item en WAREHOUSE_NATIONAL o PENDING_DISPATCH
  - address_id debe existir

ANTES de marcar DELIVERED:
  - dispatch debe tener foto de entrega
  - culmination_validated = true

ESTADO DE ORDEN se recalcula automáticamente:
  - Cada vez que un order_item cambia de estado
  - NO es un campo estático — es una query/computed
```

---

## 10. PLAN DE MIGRACION FRONTEND (NocoDB como Backend)

### 10.1 Arquitectura Propuesta

```
┌─────────────────────────────────────┐
│         apps-unaluka (Frontend)      │
│         React + Chakra UI            │
│         Puerto 5173                  │
├──────────────┬──────────────────────┤
│  Space       │  Vistas por rol:      │
│  (Frontend   │  • Ventas             │
│   custom)    │  • Compras            │
│              │  • Seguimiento        │
│              │  • Embarque           │
│              │  • Almacén            │
│              │  • Post-Venta         │
│              │  • Despacho           │
│              │  • Dashboard          │
└──────┬───────┴──────────────────────┘
       │ API calls
       ▼
┌─────────────────────────────────────┐
│     apis-unalukaglobal (Backend)     │
│     NestJS + TypeORM                 │
│     Puerto 30003                     │
├─────────────────────────────────────┤
│  NocoDB Module (ya existe)           │
│  → Queries directos a MySQL          │
│  → NO usar lookups/rollups NocoDB    │
│  → SQL JOINs para vistas compuestas  │
│  → Triggers para sincronizar estados │
└──────┬──────────────────────────────┘
       │ SQL
       ▼
┌─────────────────────────────────────┐
│          MySQL 8 (NocoDB)            │
│     Tablas de NocoDB = tablas MySQL  │
│     Se pueden consultar directo      │
└─────────────────────────────────────┘
```

### 10.2 Estrategia: NocoDB como "Supabase"

NocoDB almacena los datos en MySQL. Se puede:

1. **Leer directamente con SQL** (como ya hace Guille con PG admin)
2. **Escribir via API de NocoDB** (para mantener webhooks y automaciones)
3. **Crear vistas SQL** que JOINean las tablas sin lookups lentos
4. **El frontend lee desde el backend NestJS**, que hace queries SQL eficientes

```
Frontend (React)
    ↓ HTTP
Backend (NestJS)
    ↓ SQL JOIN queries
MySQL (tablas de NocoDB)
    ↓ NocoDB webhooks
N8N (automaciones)
```

### 10.3 Módulos del Frontend

| Módulo | Rol | Tabla principal | Acciones |
|--------|-----|-----------------|----------|
| **Ventas** | Vendedores | orders + order_items | Ver pedidos, crear ítems, asignar |
| **Compras** | Andrea, compradores | purchases | Crear compra, asignar factura, On Hold |
| **Seguimiento** | Cielo | trackings | Asignar tracking, validar, actualizar |
| **Embarque** | Embarque | shipments + trackings | Agrupar en valijas, marcar enviado |
| **Almacén** | Almacén | trackings (barcode scan) | Escanear barcode, recepcionar |
| **Post-Venta** | Coordinación | orders (post-venta fields) | Coordinar entrega, cobrar restante |
| **Despacho** | Melanie, Jean | dispatches + dispatch_items | Crear envío, asignar courier, tracking |
| **Dashboard** | Gerencia | Todas (read-only) | KPIs, estados, pipeline |

### 10.4 Query de Vista Principal (reemplaza el monolito)

```sql
-- Vista que reemplaza a Items Status + Seguimiento + Órdenes
-- Sin lookups de NocoDB — puro SQL JOIN

SELECT
  o.order_number,
  o.seller,
  o.sales_channel,
  o.company,
  oi.product_name,
  oi.sku,
  oi.quantity,
  oi.status AS item_status,
  oi.division,
  oi.purchase_type,
  p.invoice_number,
  p.purchase_status,
  p.buyer,
  p.total_cost_usd,
  t.tracking_number,
  t.tracking_status,
  t.warehouse_code,
  t.barcode_received,
  s.shipment_code,
  s.shipment_status,
  d.dispatch_code,
  d.dispatch_status,
  d.courier,
  c.nombre_completo AS client_name,
  c.telefono AS client_phone,
  addr.direccion AS delivery_address
FROM order_items oi
JOIN orders o ON oi.order_id = o.id
LEFT JOIN purchases p ON p.item_id = oi.id
LEFT JOIN trackings t ON t.purchase_id = p.id
LEFT JOIN shipments s ON t.shipment_id = s.id
LEFT JOIN dispatches d ON d.order_id = o.id
LEFT JOIN dispatch_items di ON di.dispatch_id = d.id AND di.item_id = oi.id
JOIN clients c ON o.client_id = c.id
LEFT JOIN addresses addr ON o.address_id = addr.id
WHERE oi.cancelled = false
ORDER BY o.created_at DESC;
```

**Performance:** Este query con índices apropiados corre en <100ms. NocoDB con lookups tarda segundos.

---

## 11. RECOMENDACIONES ACCIONABLES

### FASE 0: EMERGENCIA (Hoy — este fin de semana)

| # | Acción | Esfuerzo | Responsable |
|---|--------|----------|-------------|
| 0.1 | **Sincerar los 52 items fantasma** en "Almacén Nacional" sin tracking/factura — regresarlos a "Pendiente Compra" | 2h | Katy + SQL |
| 0.2 | **Limpiar código de barras** donde valor = SKU, ASIN, o "false" | 1h | SQL update |
| 0.3 | **Fix webhook N8N** — campo "Tracking" → "Tracking Compra" | 30min | Guille |
| 0.4 | **Exportar backup** completo de todas las tablas a CSV | 1h | Sebas |

### FASE 1: ESTABILIZAR (Semana 1-2)

| # | Acción | Esfuerzo | Responsable |
|---|--------|----------|-------------|
| 1.1 | **Sincerar estado de los 21,274 "Comprados"** — cruzar con Seguimiento para determinar estado real | 2-3 días | Katy + Guille + SQL |
| 1.2 | **Llenar divisiones** — match por SKU usando la tabla que Sebas ya tiene mapeada | 1 día | Sebas + SQL |
| 1.3 | **Conectar Item Seguimiento ↔ Items Status** via SQL views (no lookups) | 1 día | Guille/JP |
| 1.4 | **Documentar el modelo actual** — diagrama ER de lo que existe HOY | 4h | JP |

### FASE 2: CREAR MODELO NUEVO EN UAT (Semana 2-3)

| # | Acción | Esfuerzo | Responsable |
|---|--------|----------|-------------|
| 2.1 | **Crear las 8 tablas** del modelo propuesto en NocoDB UAT | 1 día | JP |
| 2.2 | **Escribir scripts de migración** Items Status → order_items + purchases + trackings | 2-3 días | JP + Guille |
| 2.3 | **Validar conteos**: SUM de registros migrados = registros origen | 1 día | Katy |
| 2.4 | **Poblar tabla Compra** desde campos 📌 de Items Status | 1 día | Script |

### FASE 3: FRONTEND SPACE (Semana 3-6)

| # | Acción | Esfuerzo | Responsable |
|---|--------|----------|-------------|
| 3.1 | **Módulo Despacho** en apps-unaluka — con envíos parciales | 1 semana | JP + Gian |
| 3.2 | **Módulo Post-Venta** — coordinación y cobro | 1 semana | JP + Gian |
| 3.3 | **Módulo Compras** — crear/validar purchases con estado propagado | 1 semana | JP |
| 3.4 | **Módulo Seguimiento** — trackings con actualización automática | 1 semana | JP |
| 3.5 | **Dashboard** — estados reales calculados por SQL, no copiados | 3 días | JP |

### FASE 4: MIGRACIÓN PRODUCCIÓN (Semana 6-7)

| # | Acción | Esfuerzo | Responsable |
|---|--------|----------|-------------|
| 4.1 | **Freeze de datos** — detener operación por N horas (fin de semana) | 4h | Todos |
| 4.2 | **Ejecutar migración** — scripts probados en UAT | 2h | JP + Guille |
| 4.3 | **Validar** — conteos, estados, integridad | 2h | Katy + equipo |
| 4.4 | **Switch** — redirigir frontend a nuevo modelo | 1h | JP |
| 4.5 | **Mantener tablas viejas read-only** por 2 semanas para rollback | 0 | Automático |

### QUE MANTENER

- ✅ **Clientes** (19,512 registros) — bien diseñada, solo agregar campos faltantes
- ✅ **Direcciones** (7,059) — bien diseñada
- ✅ **Tabla Compra** (167) — buen diseño, expandir y poblar
- ✅ **Tabla Despacho** (88) — buen diseño, expandir
- ✅ **Tabla Post Venta** (86) — buen diseño
- ✅ **Fórmulas de Número de Pedido** (`"UP" + (1000000 + Id)`) — mantener lógica
- ✅ **SQL directo** para queries — correcto, no usar lookups

### QUE REHACER

- 🔄 **Items Status** → Partir en ORDER_ITEMS + PURCHASES + TRACKINGS
- 🔄 **Item Seguimiento** → Rehacer como tabla de TRACKINGS (1:N con purchases, no 1:1 con items)
- 🔄 **Órdenes** → Limpiar los 17 campos denormalizados, sacar post-venta y despacho
- 🔄 **Estado General** → De campo estático (bot) a campo CALCULADO (query)
- 🔄 **Sincronización** → De bots manuales a triggers automáticos o estado calculado en el frontend

### QUE ELIMINAR

- ❌ Campos `prueba`, `Temporal`, `Analisis`
- ❌ Campos `Sheet Status *` (residuos de migración)
- ❌ Campos denormalizados cuando el frontend reemplace las vistas de NocoDB
- ❌ Las 39 vistas de Items Status (el frontend las reemplaza)

---

## RESUMEN EJECUTIVO

### El Problema en Una Frase

> **Se modeló un ERP operativo como un Google Sheet: una tabla de 181 columnas donde 6 procesos conviven, sincronizados por bots manuales que se rompen constantemente.**

### Los Números Que Importan

| Métrica | Valor | Debería Ser |
|---------|-------|-------------|
| Campos en Items Status | **181** | ~25 (solo datos del ítem) |
| Tablas con datos de compra | **1 monolito** | Tabla `purchases` dedicada |
| Items con categoría | **22%** | 100% |
| Items con estado confiable | **~30%** (estimado) | 100% |
| Sincronización de estado | **Manual (bot)** | Automática (calculado) |
| Tablas correctas abandonadas | **4** (Compra, Despacho, PV, Almacén) | 0 |

### La Solución

1. **Partir el monolito** en 8 tablas normalizadas
2. **Usar NocoDB como MySQL backend** (no su UI)
3. **Construir frontend custom** en apps-unaluka con queries SQL directos
4. **Estado calculado** en vez de copiado por bots
5. **Migrar en 7 semanas** sin detener operación (excepto 4h el día de switch)

---

*Documento generado el 2026-03-21 por análisis automatizado con acceso directo a NocoDB API.*
*Base: Unaluka Flow (podmxx7udodcg7b) — 39 tablas, 113,700+ registros totales.*
