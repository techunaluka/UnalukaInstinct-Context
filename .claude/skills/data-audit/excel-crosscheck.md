---
name: excel-crosscheck
description: Cross-check ERP data against source Excel files. Validate order counts, financial totals, and item-level data by reading the original Excel files with openpyxl.
---

# Excel Cross-Check Skill

## When to Use
- Compare ERP data with original Excel source files
- Validate specific orders/items against Excel
- Check for missing data that should have been migrated

## Source Files (in repo excels/ directory)

### Primary Sources (2026 data migrated from these)
| File | Sheet | Rows 2026 | → ERP Table |
|------|-------|-----------|-------------|
| `Segundo corte/Status Internacional 2025.xlsx` | Status2025 | 2,191 | orders + order_items |
| `Status Stock 2025.xlsx` | Stock2025 | 786 | orders + order_items |
| `Compras Internacional 2026.xlsx` | Internacional | 160 | purchases |
| `Shipment Control 2025.xlsx` | Shipment | 3,310 | trackings |
| `Envios Unaluka y Aztra 2025.xlsx` | Estructura Nueva | 3,431 | dispatches |
| `Segundo corte/Cashflow 2026.xlsx` | Data 2026 | 3,501 | cashflow_entries |
| `Segundo corte/Facturas consolidadas.xlsx` | 2026-Q1 | 5,043 | invoices |

### Key Columns in Status Internacional
- Row 3 = headers (100 columns)
- Col 2: Fecha ingreso de pedido (filter >= 2026-01-01)
- Col 3: Nro de Pedido (UP#####)
- Col 4: Código de Compra (reference_code)
- Col 5: Estado
- Col 60: Total Soles

## Usage
```python
import openpyxl

wb = openpyxl.load_workbook('excels/Segundo corte/Status Internacional 2025.xlsx',
                             read_only=True, data_only=True)
ws = wb['Status2025']
# Row 3 = headers, Row 4+ = data
headers = [cell.value for cell in list(ws.iter_rows(min_row=3, max_row=3))[0]]
for row in ws.iter_rows(min_row=4, values_only=True):
    fecha = row[2]  # Fecha ingreso
    if fecha and hasattr(fecha, 'year') and fecha.year >= 2026:
        # Process 2026 row
        pass
```

## Validation Queries
```sql
-- Compare ERP order count vs Excel 2026 rows
-- Excel Status Intl has 2,191 items for 2026
-- Excel Status Stock has 786 items for 2026
-- ERP should have ~2,974 order_items from Excel source
SELECT count(*) FROM erp.order_items oi
JOIN erp.orders o ON oi.order_id = o.id
WHERE o.notes_admin IS NULL OR o.notes_admin NOT LIKE '%NOCO:%';
-- Should be ~2,974

-- Financial cross-check
SELECT sum(oi.sale_price_pen) FROM erp.order_items oi
JOIN erp.orders o ON oi.order_id = o.id
WHERE o.notes_admin IS NULL OR o.notes_admin NOT LIKE '%NOCO:%';
-- Compare with SUM of col 60 (Total Soles) in Excel
```
