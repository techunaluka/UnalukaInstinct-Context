# MAPEO UAT NocoDB — Unaluka Flow UAT

**Fecha:** 2026-03-21
**Base UAT ID:** `p56v90ntxbbvpih`
**Base PROD ID:** `podmxx7udodcg7b`

---

## 1. ESTADO DE LA BASE UAT

La base UAT es un **clon perfecto** de producción: mismas 39 tablas, mismos registros, misma estructura. Diferencias menores:

| Aspecto | PROD | UAT |
|---------|------|-----|
| Base ID | `podmxx7udodcg7b` | `p56v90ntxbbvpih` |
| Título | Unaluka Flow | Unaluka Flow UAT |
| Campos por tabla | N | N-2 (faltan `nc_created_by`, `nc_updated_by` — audit fields) |
| Junction prefix | `nc_supm__` | `nc_q6om__` |
| PG table prefix | `nc_supm__` | `nc_q6om__` |
| Data | Producción viva | Snapshot del 2026-03-21 |

---

## 2. MAPEO DE TABLE IDs: PROD vs UAT

| Tabla | PROD Table ID | UAT Table ID | Records |
|-------|---------------|--------------|---------|
| **ERP - Items Status** | `muuqd9kbmfj9pc9` | `mbvex8r7dpot4co` | 31,000 |
| **ERP - Item Seguimiento** | `m8nrtz74eu5v3hh` | `m8b8n9hr13n2g53` | 30,833 |
| **ERP - Ordenes** | `m5hxs90ntkesz7p` | `mka0zes8lju46w2` | 24,920 |
| **ERP - Clientes** | `mh7wqwlqlrj75hm` | `m2v0erm4houcqjg` | 19,512 |
| **ERP - Direcciones** | `mdtdhbg7ypwr3nm` | `mpuw3cttvhb5ajd` | 7,059 |
| **ERP - Pagos** | `me8rebjn4v6s9bi` | `m3ewimgevl5ah57` | 397 |
| **Compra** | `moevop6rglwr6jh` | `mdzm0skzgglizax` | 167 |
| **Embarque** | `m75jckkt020dhug` | `mnigl49z4sm8kqx` | 106 |
| **Despacho** | `m4s1lj9m5zvew2g` | `m2baj4v9ae18z2d` | 88 |
| **Almacen Nacional** | `m81cprssmolwlj8` | `mfktwctva68g13j` | 87 |
| **Post Venta** | `m1p063mzq62cv6q` | `mmmsz280aahpj1o` | 86 |
| ERP - Inventario | `mao21k43x0lmkaj` | `mag3qxk27s15x3b` | 296 |
| Alexim WHR | `mw55l3me1bg6qt2` | `mkt5rtmmykr33e6` | 1,792 |
| Guia Alexim | `mybhm4psw9wixk3` | `m55v4os1y0puo8d` | 1,196 |
| Cruce | `mto85jtr0ic964n` | `m23b5a4dmvmhwnt` | 85 |
| Producto | `majxur5zqfuen1r` | `m69f3estnsw8fx5` | 190 |
| Transporte | `m0641h0jnmc3ra6` | `muws4atst2lxzvn` | 17 |
| Viajes programados | `m7rrtsuoefcf1ks` | `mpp5vtso6xf4jce` | 28 |
| Facturacion | `m33z14iiqz5unwp` | `mfleuw6dv4dsvmw` | 13 |
| Feriados | `mfq36p0dm4wfi30` | `mldqie2jm99wfhq` | 14 |
| Requerimiento | `m3s067ua3vbw4sz` | `m1yjya1ivxt1avo` | 55 |
| Compra Stock | `me18o4sfoetbk3y` | `mh1svyq2pwzcxzj` | 133 |
| Seguimiento Stock | `mkwvhklckc0v31v` | `mtgi1g8xnzvm1rl` | 307 |
| Atencion B2B | `mvbtn6hq7uxb34l` | `mtrme58mvnrkp8b` | 4 |
| Pagos temporal | `mqlcdg04onxhetw` | `mj134aee9nt7hu0` | 149 |
| Meta | `mdji597gixotxg6` | `memxaz2kehmjzhp` | 366 |
| SISTEM-Codigos Envio Secuencia | `md5nb1sbxe2217j` | `m8kyqwnbzd3ozkv` | 10 |
| Ubicacion | `m6vda40pn4z8aag` | `mt54jcb144qsnh3` | 1,875 |
| Factor Meta | `mr6gpna01bs5s3c` | `my0aqbxyn0w877a` | 40 |
| Empresas | `msruvg1a5kzunop` | `mnl1x63ectnhxtt` | 3 |
| Canal de Ventas | `md9mep2b8bhtral` | `m2ilmsn7hsz1bai` | 59 |
| SISTEM - Changes | `mlgtc4q3koiz5ov` | `mum0asg0p8kes4g` | 5,517 |
| Pedidos-Cot | `mpwlpqz7rhrkf34` | `mg8rtc3ssjva3r3` | 2 |
| Tarifario Viajeros | `m4h7gi4misd9xr4` | `m46bfms6dl719gg` | 2 |
| Etiquetas MKP Stock | `m2m7lteizg1hdxx` | `mozf6juaw7v6qpj` | 98 |
| Categorias | `m2wkb3obgej3x0u` | `mkmgq8iwnlkml6q` | 76 |
| Tabla-1 | `mhhdmoytaoxc3f8` | `me7340bth3miswf` | 0 |
| Inventario Prueba | `moopuje263ep36h` | `mrxsdwgyzbus1d7` | 1 |
| Facturacion Secuencias | `mn9yot723abbcqe` | `m2kuflxlfhjox5m` | 2 |

---

## 3. ACCESO API

### REST API (funciona para ambas bases)
```
URL:      https://apps.unalukaglobal.com
Token:    xc-token: ${NOCODB_API_KEY}
Base UAT: p56v90ntxbbvpih

Ejemplo: GET /api/v1/db/data/noco/p56v90ntxbbvpih/{tableId}
```

### MCP (solo UAT)
```
Token MCP: hu0MKnLCmUl1agkL7pC7KwiUKhqa2jfw
Endpoint:  https://apps.unalukaglobal.com/mcp/ncrsnjx67nxucc77
```

### PostgreSQL Directo
```
Host:     db-postgresql-nyc1-64435-do-user-22892824-0.m.db.ondigitalocean.com
Port:     25060
Database: prod_apps_nocodb   (misma DB — UAT tables con prefix nc_q6om__)
User:     doadmin
Password: ${NOCODB_PG_PASSWORD}
SSL:      require

-- Tablas UAT en PG:
PROD: SELECT * FROM "nc_supm__ERP - Items Status"
UAT:  SELECT * FROM "nc_q6om__ERP - Items Status"
```

---

## 4. CONFIGURACION BACKEND ACTUAL

### Archivos clave

| Archivo | Propósito |
|---------|-----------|
| `apis-unalukaglobal/src/config/app-configurations.ts` | Config central — lee env vars |
| `apis-unalukaglobal/src/modules/core/services/nocdb/nocodb.service.ts` | Servicio NocoDB REST |
| `apis-unalukaglobal/src/modules/core/services/nocdb/postgres/nocodb-postgres.service.ts` | Acceso PG directo |
| `apis-unalukaglobal/src/modules/core/services/nocdb/postgres/nocodb-postgres.constants.ts` | Constantes PG (table names) |
| `apis-unalukaglobal/src/modules/business/nocodb/unaluka-global.service.ts` | Servicio negocio NocoDB |

### Table IDs hardcodeados (PROBLEMA)

Actualmente los table IDs están **hardcodeados** como constantes, NO como env vars:

```typescript
// nocodb.service.ts + unaluka-global.service.ts
CLIENTES_TABLE_ID    = 'mh7wqwlqlrj75hm'    // PROD
ORDENES_TABLE_ID     = 'm5hxs90ntkesz7p'     // PROD
ITEMS_STATUS_TABLE_ID = 'muuqd9kbmfj9pc9'    // PROD
PAGOS_TABLE_ID       = 'me8rebjn4v6s9bi'     // PROD
DIRECCIONES_TABLE_ID = 'mdtdhbg7ypwr3nm'     // PROD
DESPACHO_TABLE_ID    = 'm4s1lj9m5zvew2g'     // PROD
```

### PG table names hardcodeados

```typescript
// nocodb-postgres.constants.ts
schema:     'public'
itemStatus: 'nc_supm__ERP - Items Status'     // PROD prefix
orders:     'nc_supm__ERP - Ordenes'           // PROD prefix
customers:  'nc_supm__ERP - Clientes'          // PROD prefix
shipments:  'nc_supm___Despacho'               // PROD prefix
```

### Env vars de NocoDB

```bash
# .env.example (NO están seteados en local)
NOCODB_API_KEY=
NOCODB_BASE_URL=
NOCODB_PG_HOST=
NOCODB_PG_PORT=5432
NOCODB_PG_DATABASE=
NOCODB_PG_USERNAME=
NOCODB_PG_PASSWORD=
NOCODB_PG_SSL_MODE=require
NOCODB_PG_SSL_CA_PATH=
```

---

## 5. QUE CAMBIAR PARA CONECTAR BACKEND UAT a NocoDB UAT

### 5.1 Mover Table IDs a env vars

Crear env vars para cada table ID:

```bash
# .env (local/UAT)
NOCODB_BASE_URL=https://apps.unalukaglobal.com
NOCODB_API_KEY=${NOCODB_API_KEY}
NOCODB_BASE_ID=p56v90ntxbbvpih

# Table IDs — UAT
NOCODB_TABLE_CLIENTES=m2v0erm4houcqjg
NOCODB_TABLE_ORDENES=mka0zes8lju46w2
NOCODB_TABLE_ITEMS_STATUS=mbvex8r7dpot4co
NOCODB_TABLE_ITEM_SEGUIMIENTO=m8b8n9hr13n2g53
NOCODB_TABLE_PAGOS=m3ewimgevl5ah57
NOCODB_TABLE_DIRECCIONES=mpuw3cttvhb5ajd
NOCODB_TABLE_COMPRA=mdzm0skzgglizax
NOCODB_TABLE_DESPACHO=m2baj4v9ae18z2d
NOCODB_TABLE_POST_VENTA=mmmsz280aahpj1o
NOCODB_TABLE_EMBARQUE=mnigl49z4sm8kqx
NOCODB_TABLE_ALMACEN_NACIONAL=mfktwctva68g13j
NOCODB_TABLE_SEGUIMIENTO_STOCK=mtgi1g8xnzvm1rl
NOCODB_TABLE_COMPRA_STOCK=mh1svyq2pwzcxzj

# PG — misma DB, diferentes prefijos de tabla
NOCODB_PG_HOST=db-postgresql-nyc1-64435-do-user-22892824-0.m.db.ondigitalocean.com
NOCODB_PG_PORT=25060
NOCODB_PG_DATABASE=prod_apps_nocodb
NOCODB_PG_USERNAME=doadmin
NOCODB_PG_PASSWORD=${NOCODB_PG_PASSWORD}
NOCODB_PG_SSL_MODE=require
NOCODB_PG_TABLE_PREFIX=nc_q6om__
```

### 5.2 Actualizar constantes PG

```typescript
// nocodb-postgres.constants.ts — cambiar a dinámico
const prefix = process.env.NOCODB_PG_TABLE_PREFIX || 'nc_supm__';

export const NOCODB_PG_TABLES = {
  schema: 'public',
  itemStatus: `${prefix}ERP - Items Status`,
  orders: `${prefix}ERP - Ordenes`,
  customers: `${prefix}ERP - Clientes`,
  events: `${prefix}_SYSTEM - Tracking`,
  shipments: `${prefix}_Despacho`,
};
```

### 5.3 Actualizar Link Field IDs

Los link field IDs también cambian entre PROD y UAT. Los principales:

| Link | PROD Field ID | UAT Field ID |
|------|---------------|--------------|
| Order → Clients | `c638eaooq7rpqgo` | (necesita mapear) |
| Order → Items | `cuico9fz94z1gjh` | (necesita mapear) |
| Order → Address | `cqccypqgdnvhiyx` | (necesita mapear) |
| Pagos → Ordenes | `czbxu68wnuq3pwj` | (necesita mapear) |

Para obtener estos, hacer `GET /api/v1/db/meta/tables/{uatTableId}` y buscar campos tipo `LinkToAnotherRecord`.

---

## 6. CONFIGURACION FRONTEND

### Actual
```bash
# apps-unaluka/.env
VITE_API=http://localhost:30003      # Backend local
VITE_AUTH=http://localhost:4200       # Auth local
```

### Para UAT
```bash
# apps-unaluka/.env.uat
VITE_API=http://104.248.208.211:30003   # Backend UAT
VITE_AUTH=https://auth.unaluka.com       # Auth UAT
```

### Para desarrollo local contra backend UAT
```bash
# apps-unaluka/.env.local
VITE_API=http://localhost:30003      # Backend local apuntando a NocoDB UAT
```

El frontend NO se conecta directamente a NocoDB — todo pasa por el backend. Los env vars `VITE_NOCODB_STOCK_TOKEN` y `VITE_NOCODB_STOCK_TABLE_ID` en `.env` están deprecados y no se usan.

---

## 7. PASOS PARA CONECTAR TODO

### Paso 1: Backend — Env vars NocoDB UAT (local)
```bash
# Agregar a apis-unalukaglobal/.env
NOCODB_BASE_URL=https://apps.unalukaglobal.com
NOCODB_API_KEY=${NOCODB_API_KEY}
NOCODB_PG_HOST=db-postgresql-nyc1-64435-do-user-22892824-0.m.db.ondigitalocean.com
NOCODB_PG_PORT=25060
NOCODB_PG_DATABASE=prod_apps_nocodb
NOCODB_PG_USERNAME=doadmin
NOCODB_PG_PASSWORD=${NOCODB_PG_PASSWORD}
NOCODB_PG_SSL_MODE=require
```

### Paso 2: Backend — Refactorizar table IDs a env vars
Cambiar constantes hardcodeadas por `appConfigurations().nocoDB.tableIds.*`

### Paso 3: Backend — Refactorizar PG table prefix
Cambiar `nc_supm__` hardcodeado por env var `NOCODB_PG_TABLE_PREFIX`

### Paso 4: Backend — Mapear link field IDs del UAT
Query los schemas de las tablas UAT y actualizar los field IDs de links

### Paso 5: Frontend — Sin cambios necesarios
El frontend se conecta al backend, no a NocoDB directamente. Solo necesita `VITE_API` apuntando al backend correcto.

### Paso 6: Probar flujo completo
1. Backend local con env vars UAT → levanta en puerto 30003
2. Frontend local con `VITE_API=http://localhost:30003`
3. Verificar: crear orden, crear item, cambiar estado → todo en NocoDB UAT

---

## 8. RESUMEN DE IDs CRITICOS

### Para copiar directo al .env del backend UAT:

```bash
# === NocoDB UAT Configuration ===
NOCODB_BASE_URL=https://apps.unalukaglobal.com
NOCODB_API_KEY=${NOCODB_API_KEY}
NOCODB_BASE_ID=p56v90ntxbbvpih

# Table IDs (UAT)
NOCODB_TABLE_CLIENTES=m2v0erm4houcqjg
NOCODB_TABLE_ORDENES=mka0zes8lju46w2
NOCODB_TABLE_ITEMS_STATUS=mbvex8r7dpot4co
NOCODB_TABLE_ITEM_SEGUIMIENTO=m8b8n9hr13n2g53
NOCODB_TABLE_PAGOS=m3ewimgevl5ah57
NOCODB_TABLE_DIRECCIONES=mpuw3cttvhb5ajd
NOCODB_TABLE_COMPRA=mdzm0skzgglizax
NOCODB_TABLE_DESPACHO=m2baj4v9ae18z2d
NOCODB_TABLE_POST_VENTA=mmmsz280aahpj1o
NOCODB_TABLE_EMBARQUE=mnigl49z4sm8kqx
NOCODB_TABLE_ALMACEN=mfktwctva68g13j

# PostgreSQL (same DB, different table prefix)
NOCODB_PG_HOST=db-postgresql-nyc1-64435-do-user-22892824-0.m.db.ondigitalocean.com
NOCODB_PG_PORT=25060
NOCODB_PG_DATABASE=prod_apps_nocodb
NOCODB_PG_USERNAME=doadmin
NOCODB_PG_PASSWORD=${NOCODB_PG_PASSWORD}
NOCODB_PG_SSL_MODE=require
NOCODB_PG_TABLE_PREFIX=nc_q6om__
```
