# 0011 — Purchase Invoices & Inventory Stock Movement Model

## Problem

Item quantities must never be edited arbitrarily on the item catalog form (`AddItemPage`), because doing so breaks auditability and accounting integrity. Operators need legitimate, documented stock movement operations to bring inventory into the store before selling it via Point of Sale.

## Domain Model: Inventory Stock Movements

All changes to item stock quantity flow through documented operations:

| Direction | Operation | Status |
| --- | --- | --- |
| **IN (+)** | **Purchase Invoice (`فاتورة شراء`)** | Implemented in this spec |
| **IN (+)** | **Opening Stock (`رصيد افتتاحي`)** | Planned follow-up |
| **IN (+)** | **Sales Return (`مرتجع مبيعات`)** | Planned follow-up |
| **OUT (−)** | **Retail Sale / POS (`فاتورة مبيعات`)** | Implemented (spec 0010) |
| **OUT (−)** | **Purchase Return (`مرتجع مشتريات`)** | Planned follow-up |
| **OUT (−)** | **Stock Adjustment / Damage (`تسوية جردية / تالف`)** | Planned follow-up |
| **MOVE (↔)** | **Warehouse Transfer (`تحويل بين المستودعات`)** | Planned follow-up |

### Catalog Form Cleanup
- Remove unused `_quantityController`, `_purchasePriceController`, and `_sellPriceController` from `AddItemPage`.
- Editing an item's catalog metadata preserves its existing `quantity`, `purchasePrice`, `sellPrice`, and `warehouseId`.

## Chosen Behavior: Purchase Invoices (`فواتير الشراء`)

### 1. Purchase Invoices List (`/purchases`)
- Accessible from the Home sidebar ("Purchase Invoices" / `فواتير الشراء`) and via route `/purchases`.
- Displays KPI summary cards (completed purchase invoices, total purchase spend, total units purchased).
- Supports searching by invoice number (`PUR-YYYYMMDD-XXXX`), supplier name, supplier reference invoice number, warehouse name, or item name.
- Tapping any purchase invoice opens a detailed breakdown dialog.

### 2. Create Purchase Invoice (`/purchases/new`)
- Creating/saving a purchase invoice requires an authenticated operator with an active store (`AppAccessGuard.requireStore`).
- Required fields:
  - **Supplier Name** (free-text in v1; optional Supplier Phone and Supplier Invoice Reference #).
  - **Target Warehouse** (required dropdown loaded from `WarehouseRepository`, defaulting to the store's default active warehouse).
  - **At least one Line Item** selected from the catalog, each with:
    - `quantity > 0`
    - `unitCost >= 0` (unit purchase cost)
    - Optional `updatedSellPrice` (pre-filled with item's current `sellPrice` when > 0; if entered > 0, updates the item's `sellPrice`).
- Optional fields: Payment Status (`Paid`, `Unpaid`, `Partial`), flat discount (`0 <= discount <= subtotal`), VAT toggle/rate (defaults to store VAT config), and notes.
- `CreatePurchaseInvoiceUseCase`:
  - Validates supplier name, target warehouse, and all line items.
  - Fetches fresh items from `ItemsService`, increments each item's `quantity` by `line.quantity`, updates `purchasePrice` to `line.unitCost`, updates `sellPrice` when `updatedSellPrice > 0`, and assigns `warehouseId` to the selected target warehouse.
  - Rolls back all item updates if any update or invoice save fails.
  - Generates sequential invoice numbers (`PUR-YYYYMMDD-XXXX`) and persists via `PurchaseInvoicesRepository` (`SharedPreferences` key `purchase_invoices_list`, ready to swap for a remote API later).

## Acceptance Criteria

1. `AddItemPage` no longer contains unused quantity/price controllers and preserves existing stock/prices/warehouse when editing an item.
2. Operators can create a Purchase Invoice targeting a warehouse with one or more catalog items.
3. Saving a Purchase Invoice increments each item's `quantity`, updates `purchasePrice` to the invoice line's `unitCost`, updates `sellPrice` when provided, and assigns the target `warehouseId`.
4. Items purchased via a Purchase Invoice immediately show their updated stock and sell price in Point of Sale (`/pos`).
5. All new UI strings use `AppLocalizations` (AR/EN) with RTL-safe layout.
6. `flutter analyze` reports no new issues and all purchases unit/widget tests pass.
