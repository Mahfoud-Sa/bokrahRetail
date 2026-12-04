# 0010 — Point of Sale (POS) Selling & Sales History

## Problem

Operators can manage their retail catalog (items, categories, departments, companies, warehouses, barcodes), but there is no Point of Sale workflow to sell items to customers, deduct inventory stock, issue a Retail Tax Receipt, or review completed sales transactions.

## Chosen Behavior

### 1. Point of Sale (`/pos`)
- Desktop-first split layout (catalog on the start side, active cart and totals on the end side; responsive stacked/tabbed layout on narrow viewports).
- Operators search items by name, brand, company, or exact barcode/QR code. Pressing Enter on a barcode match adds one unit directly to the cart.
- Each catalog item card displays its price, available stock count, and stock status (`In Stock`, `Low Stock`, `Out of Stock`).
- **Stock limit invariant**: Out-of-stock items (`quantity <= 0`) cannot be added to the cart, and cart quantities cannot exceed the item's available `quantity`.
- Cart panel supports incrementing/decrementing line quantities, removing lines, clearing the cart, and applying an optional flat discount (`0 <= discount <= subtotal`).
- Tax calculation reads the active `StoreProfile` (`StoreEntity.isTaxEnabled` and `StoreEntity.taxRate`). When tax is enabled, VAT is computed on the discounted subtotal (`(subtotal - discount) * (taxRate / 100)`).

### 2. Cash Checkout & Stock Deduction
- Clicking Checkout requires an authenticated operator with an active store (`AppAccessGuard.requireStore`). Guests can explore the POS screen in read-only mode.
- Cash checkout dialog displays the grand total, quick cash denomination buttons (exact amount + rounded bills), cash received input, live change due, and optional customer name and notes.
- Completing a sale is blocked if `amountReceived < grandTotal` or if any cart item no longer has sufficient stock.
- `CompleteSaleUseCase` re-validates every line item against current catalog stock via `ItemsService`, deducts sold quantities (`item.quantity - soldQty`), persists the `SaleEntity` with a sequential receipt number (`INV-YYYYMMDD-XXXX`), and returns the completed sale.
- On success, the cart clears, catalog stock refreshes immediately, and the **Retail Tax Receipt** dialog opens automatically.

### 3. Retail Tax Receipt
- Displays store name (Arabic/English), tax/VAT number, commercial registration, receipt number, timestamp, cashier/operator name, customer name (if provided), itemized lines, subtotal, discount, tax amount & rate, grand total, payment method (`Cash`), amount received, change due, and store warranty/return footer notes.

### 4. Sales History (`/sales` & Home Sidebar)
- Replaces the "Transactions" coming-soon placeholder in `HomePage` with `SalesHistoryPage`.
- Displays summary KPI cards (total sales count, total revenue, items sold), search by receipt number / customer / item name, and a list of completed sales.
- Selecting any sale opens its Retail Tax Receipt.

## Data & Persistence

- New feature module under `lib/app/features/sales/` following the full layered architecture (`domain/`, `data/`, `presentation/`).
- Local persistence via `SharedPreferences` (`SalesLocalDataSourceImpl`, key `sales_list`) behind `SalesRepository`, ready to plug into a remote sales API later.
- Payment method modeled as `SalePaymentMethod` enum (`cash` in v1; extensible for card/split/credit).

## Routes & Navigation

- `/pos`: Point of Sale screen (General route; checkout guarded by `AppAccessGuard.requireStore`).
- `/sales`: Sales History screen (General route).
- Home sidebar: adds "Point of Sale" (`نقطة البيع`) entry accessible to all operators and wires "Transactions" (`المبيعات والمعاملات`) to `SalesHistoryPage`.

## Acceptance Criteria

1. Operators can search/filter catalog items, scan/enter a barcode, add items to the cart, adjust quantities, apply a discount, and complete a cash sale.
2. Adding an out-of-stock item or exceeding available stock is blocked in both the UI and `CompleteSaleUseCase`.
3. Completing a sale deducts each sold item's `quantity` in `ItemsService` and persists the sale in `SalesRepository`.
4. Tax, discount, grand total, and change due match `PosCalculator` unit tests.
5. After checkout, a Retail Tax Receipt is displayed and the sale appears in Sales History.
6. All new user-facing text uses `AppLocalizations` (AR/EN) with RTL-safe layout.
7. `flutter analyze` reports no new issues and `flutter test` passes.
