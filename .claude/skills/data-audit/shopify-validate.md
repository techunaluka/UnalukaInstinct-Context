---
name: shopify-validate
description: Validate ERP orders against Shopify stores (Unaluka, Aztra). Cross-check order totals, item counts, and fulfillment status.
---

# Shopify Validation Skill

## When to Use
- Validate Shopify orders exist in ERP
- Cross-check totals between Shopify and ERP
- Verify fulfillment status matches

## Shopify Stores

### Unaluka.com
```
Domain: unaluka.myshopify.com
Token: ${SHOPIFY_UNALUKA_TOKEN}
```

### Aztra
```
Domain: gp7qnc-0e.myshopify.com
Token: ${SHOPIFY_AZTRA_TOKEN}
```

## Usage
```python
import requests

def get_shopify_orders(domain, token, since='2026-01-01', limit=250):
    orders = []
    url = f"https://{domain}/admin/api/2024-01/orders.json?status=any&created_at_min={since}T00:00:00-05:00&limit={limit}"
    headers = {'X-Shopify-Access-Token': token}
    while url:
        resp = requests.get(url, headers=headers).json()
        orders.extend(resp.get('orders', []))
        # Pagination
        link = resp.get('link', '')
        url = None  # Parse link header for next page if needed
    return orders

# Cross-check with ERP
# ERP orders with shopify_order field populated → compare with Shopify API
```

## Validation Checks
1. Every ERP order with `shopify_order IS NOT NULL` should exist in Shopify
2. Shopify `total_price` should approximate ERP `total_sale_pen` (may differ by exchange rate)
3. Shopify `financial_status` (paid/pending) should align with ERP `order_status`
4. Count of Shopify 2026 orders vs ERP orders with Shopify reference
