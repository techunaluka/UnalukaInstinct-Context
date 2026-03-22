# UnalukaInstinct-Context

Repositorio de contexto para la auditoría de migración de datos 2026 — Unaluka Group ERP.

## Setup para Sebas

### 1. Clonar el repo
```bash
git clone https://github.com/techunaluka/UnalukaInstinct-Context.git
cd UnalukaInstinct-Context
```

### 2. Instalar dependencias Python
```bash
pip install psycopg2-binary openpyxl requests pandas
```

### 3. Copiar los Excel
Los archivos Excel son demasiado grandes para GitHub (307MB). Cópialos manualmente:
```
# Desde el servidor/shared drive:
C:\DevUnaluka\Excels procesos\ → excels/
C:\DevUnaluka\sale.channel (sale.channel) (2).xlsx → excels/
C:\DevUnaluka\Categorías finales 2026.xlsx → excels/
```

### 4. Abrir con Claude Code
```bash
claude
```
El CLAUDE.md ya tiene todas las conexiones y el contexto. Las skills de auditoría se cargan automáticamente.

## Estructura
```
├── CLAUDE.md                          # Contexto principal + credenciales
├── .claude/
│   ├── settings.json                  # Permisos
│   ├── settings.local.json            # MCP servers
│   └── skills/data-audit/             # 3 skills de auditoría
│       ├── data-audit.md              # Auditoría general (PG + NocoDB)
│       ├── shopify-validate.md        # Validación Shopify
│       └── excel-crosscheck.md        # Cross-check Excel
├── docs/
│   ├── migration/                     # 12 documentos de migración
│   ├── schema/                        # SQL schema + propuesta
│   └── erp-backend/                   # Roadmap del ERP nuevo
├── excels/                            # Archivos Excel fuente (copiar manualmente)
│   ├── Segundo corte/                 # Status Intl, Facturas, Cashflow, etc.
│   ├── *.xlsx                         # 24 archivos principales
│   └── sale.channel.xlsx              # Canales de venta
└── .env.example                       # Template de variables de entorno
```

## Conexiones rápidas

| Sistema | Cómo conectar |
|---------|---------------|
| ERP PostgreSQL | `psql "host=unaluka-ultrainstinct-do-user-22892824-0.g.db.ondigitalocean.com port=25060 dbname=defaultdb user=doadmin sslmode=require"` |
| NocoDB PG | `psql "host=db-postgresql-nyc1-64435-do-user-22892824-0.m.db.ondigitalocean.com port=25060 dbname=prod_apps_nocodb user=doadmin sslmode=require"` |
| NocoDB API | `curl -H "xc-token: ${NOCODB_API_KEY}" https://apps.unalukaglobal.com/api/v1/...` |
| Shopify Unaluka | `curl -H "X-Shopify-Access-Token: ${SHOPIFY_UNALUKA_TOKEN}" https://unaluka.myshopify.com/admin/api/2024-01/orders.json` |
