# 0012 — Document Designer & Template Management

> **Architecture Decision:** See [`docs/adr/0009-document-rendering-and-template-architecture.md`](../adr/0009-document-rendering-and-template-architecture.md).
> **Discovery Baseline:** [`bokrah-document-designer-discovery.md`](../../bokrah-document-designer-discovery.md).

## Problem

Business documents in Bokrah Retail are currently rendered by separate, hardcoded Flutter dialogs (`SaleReceiptDialog` for **Retail Tax Receipts**, `PurchaseInvoiceDetailsDialog` for **Purchase Invoices**) and a static sample card (`RetailReceiptPreview` in `StoreInfoPage`). Operators cannot customize document layout, columns, headers, footers, or how product names are composed from item attributes, nor can they export PDFs, print to Windows printers, or assign different templates and paper sizes (e.g., 80mm thermal vs. A4) per workstation.

## Domain Vocabulary

Aligned with `GLOSSARY.md`, this spec introduces the following presentation-layer concepts:

- **Document Template (`قالب مستند`)**: A versioned, store-scoped visual configuration defining sections, column visibility/order, product name composition, and header/footer presentation for a specific document type.
- **Printer Configuration (`إعدادات الطابعة`)**: A workstation-local printing profile defining target OS printer, paper size/width, orientation, margins, and copy count — strictly decoupled from template content.
- **Workstation Document Binding (`ربط قالب محطة العمل`)**: A workstation-local association mapping a supported document type on the current computer to a selected **Document Template** and **Printer Configuration**.
- **Document View Model (`نموذج عرض المستند`)**: A presentation-only read model assembled from a persisted transaction, its line-item snapshots, and the active **Store Profile** (`StoreEntity`).

## Supported Document Types

Document types are managed through an extensible registry (`DocumentTypeRegistry`). **Only implemented and enabled document types are exposed in the UI.**

| Document Type | Key | Initial Scope | Source Entity |
| --- | --- | --- | --- |
| **Retail Tax Receipt** (Sales Invoice) | `sales_invoice` | **Enabled (Phase 1)** | `SaleEntity` (`lib/app/features/sales/`) |
| **Purchase Invoice** | `purchase_invoice` | **Enabled (Phase 1)** | `PurchaseInvoiceEntity` (`lib/app/features/purchases/`) |
| Payment Receipt / Payment Voucher | `receipt_voucher`, `payment_voucher` | Future (hidden) | Not yet implemented |
| Sales Return / Purchase Return | `sales_return`, `purchase_return` | Future (hidden) | Planned (`0011`) |
| Stock Adjustment / Warehouse Transfer | `stock_adjustment`, `warehouse_transfer` | Future (hidden) | Planned (`0011`) |
| Quotation / Barcode & Product Labels | `quotation`, `barcode_label` | Future (hidden) | Not yet implemented |

Future document types must not appear in template creation menus, selectors, or workstation bindings until their corresponding domain feature is implemented and registered as enabled.

## Chosen Behavior

### 1. Template Management

- Operators with store settings management access (`StoreEntity.canManageSettings` / `PermissionGuard`) can create, edit, duplicate, delete (non-system-default), and set default **Document Templates** per supported document type.
- Multiple templates may coexist for the same document type (e.g., "80mm POS Receipt" and "A4 Tax Invoice" for `sales_invoice`).
- Built-in default templates are seeded automatically per supported document type and can be duplicated or reset to defaults.
- Each template stores a versioned schema (`schemaVersion: 1`) containing configurable sections:
  1. **Document Header**
  2. **Business & Party Information** (Store + Customer or Supplier)
  3. **Document Items Table**
  4. **Financial Summary**
  5. **Document Footer**
- Supported sections can be enabled, disabled, configured, and reordered via drag/reorder controls (`ReorderableListView`).

### 2. Product Name Composition & Historical Snapshot Integrity

- Templates configure how each item's displayed name is composed from **verified `ItemEntity` fields only**:
  - `name` (Product Name — always available as fallback)
  - `subname` (Subtitle)
  - `popularNames` (Common / Popular Name)
  - `company` (Company / Manufacturer Name)
  - `brand` (Brand)
  - `shortDescription` (Short Description)
  - `fullDescription` (Full Description)
  - `manufactureYear` (Manufacturing Year)
  - `colors` (Color)
  - `size` (Size)
  - `barcodes` (Primary Barcode)
- Unavailable fields (`SKU`, `Model`, custom attributes) must **not** be offered.
- Operators select which fields to include, arrange their order, and choose a separator (e.g., `" - "`, `" | "`, `" "`, `" / "`). Empty or null field values are omitted cleanly without trailing or duplicate separators.
- **Historical Consistency Requirement:**
  - When a **Retail Tax Receipt** (`CompleteSaleUseCase`) or **Purchase Invoice** (`CreatePurchaseInvoiceUseCase`) is created, each line item captures an immutable `productSnapshot` (holding the available product attributes at transaction time) and/or the resolved `composedDisplayName` alongside existing fields (`itemId`, `itemName`, `barcode`).
  - Reprinting or viewing a historical transaction reads exclusively from the persisted line-item snapshot; later edits to `ItemEntity` must never mutate historical document output.
  - Legacy transactions created prior to this spec (without `productSnapshot`) gracefully fall back to `itemName` and `barcode`.

### 3. Document Items & Column Management

- Operators can show/hide supported columns, reorder columns, configure custom column labels (with AR/EN defaults), configure alignment (`start`, `center`, `end`), and control product name presentation.
- Available columns are strictly capability-driven per document type based on persisted line-item fields:

| Column | `sales_invoice` (`SaleLineItemEntity`) | `purchase_invoice` (`PurchaseInvoiceLineEntity`) |
| --- | --- | --- |
| Row Index (`#`) | Supported | Supported |
| Item Display Name (composed) | Supported | Supported |
| Barcode | Supported | Supported |
| Measurement Unit | **Unavailable** (hidden — no unit snapshot on sales lines) | Supported (`unitSnapshot` / `unitDisplayLabel`) |
| Quantity | Supported (`quantity`) | Supported (`quantity`) |
| Unit Price / Unit Cost | Supported (`unitPrice`) | Supported (`unitCost`) |
| Line Total | Supported (`lineTotal`) | Supported (`lineTotal`) |

- Unsupported columns (e.g., per-line discount, per-line tax, sales measurement unit) must not appear as configurable options.

### 4. Document Header, Financial Summary & Document Footer

- **Header Elements** (visibility & ordering configurable): Store Name (`nameAr`/`nameEn`), Store Logo (`StoreEntity.logo`), Store Address & Contact (`address`, `phone`, `email`), Tax Registration Number (`taxNumber`), Commercial Registration Number (`commercialRegistration`), Document Title, Document Number (`receiptNumber` / `invoiceNumber`), Document Date (`createdAt`), Customer (`customerName`) or Supplier (`supplierName`, `supplierPhone`, `supplierInvoiceNumber`) & Warehouse (`warehouseName`) info, and Custom Header Notes (`StoreEntity.receiptHeaderNote` or template override).
- **Financial Summary** (presentation-only; never alters `PosCalculator` or `PurchaseCalculator`):
  - `sales_invoice`: `subtotal`, `discount`, derived `taxableAmount` (`subtotal - discount`), `taxRate`, `taxAmount`, `total`, `amountReceived`, `changeDue`, `paymentMethod`.
  - `purchase_invoice`: `subtotal`, `discount`, derived `taxableAmount` (`subtotal - discount`), `taxRate`, `taxAmount`, `total`, `paymentStatus`.
  - Unavailable financial fields (shipping fees, additional charges, paid/remaining balance on purchases, credit balance on sales) must not be exposed.
- **Footer Elements** (visibility & ordering configurable): `StoreEntity.receiptFooterNote`, `StoreEntity.warrantyPolicy`, `StoreEntity.returnPolicy`, custom template footer note, and transaction `notes`.
- **Single Source of Truth for Store Data:** Store identity, tax numbers, policies, and logo remain managed in **Store Profile** (`StoreInfoPage` / `StoreEntity`). Templates control only whether and where those fields appear.

### 5. Workstation & Printer Association

- **Decoupled Concepts:**
  - `DocumentTemplate` defines *content and visual layout* (store-scoped).
  - `PrinterConfiguration` defines *how and where* to print (workstation-local): selected OS printer name (or system default / PDF-only), paper size (`A4`, `A5`, `Thermal 80mm`, `Thermal 58mm`, custom width), page orientation (`portrait` / `landscape`), margins (`top`, `bottom`, `left`, `right` in mm), and `copies` (default `1`).
  - `WorkstationDocumentBinding` maps `(documentType)` on the current computer → `(templateId, printerConfigId)`.
- Different workstations operating on the same Store can independently bind `sales_invoice` to an 80mm thermal template/printer at a POS terminal and an A4 template/printer at an admin workstation.
- Missing or offline printers on a workstation fall back gracefully to the system print dialog or PDF export without crashing.

### 6. Live Preview, Designer UI, Routing & Access Control

- **Route:** `/document-designer` added to `AppRoutes.routers` (`lib/app/config/routes.dart`) as a **Guarded Route** (requires authenticated operator with active store; edit actions gated by `StoreEntity.canManageSettings` / `PermissionGuard`, read-only preview for Managers, restricted for Staff/Guests). Accessible from Home navigation / Settings.
- **Split-Pane Interface:** Following the `StoreInfoPage` Tab 4 pattern and `bokrah_design_system` tokens (`BkCard`, `BkSectionHeader`, `BkButton`, `BkSpace`, `BkRadius`):
  - **Left/Start Pane:** Document type selector (enabled types only), template selector/actions (New, Duplicate, Reset, Delete), tabbed or sectioned configuration controls (Header, Product Name Composer, Items & Columns, Financial Summary, Footer, Printer & Workstation Binding).
  - **Right/End Pane:** Live WYSIWYG preview updating immediately on every configuration change, populated with representative sample data (and optional preview of an actual recent transaction when available), with toggleable paper-width framing (e.g., 80mm vs. A4) and RTL/LTR preview fidelity.
- **Unified Viewer Integration:**
  - `SaleReceiptDialog` and `PurchaseInvoiceDetailsDialog` are updated to render via the shared Document Renderer using the active workstation binding, with **Print** and **Export PDF** actions.
  - `RetailReceiptPreview` in `StoreInfoPage` delegates to the same shared renderer so preview and printed output stay consistent.
- **Localization:** All new user-facing strings use `AppLocalizations` (`lib/app/config/l10n/` AR + EN) with `EdgeInsetsDirectional` / RTL-safe layouts.

## Out of Scope (Initial Phase)

- Implementing new transaction types (vouchers, returns, quotations, stock adjustments, transfers, barcode labels).
- Modifying financial calculation rules in `PosCalculator` or `PurchaseCalculator`, or adding missing accounting fields (shipping, additional charges, partial purchase payments, credit sales).
- Adding `SKU`, `Model`, variants, or user-defined custom attributes to `ItemEntity`.
- Full ZATCA Phase 2 e-invoicing / cryptographic stamping or advanced 1D/2D barcode generation.
- Raw ESC/POS hardware command streaming (cash-drawer kick / raw cutter bytes) — initial thermal printing uses Windows OS print spooler via PDF page sizing.
- Modifying backend ASP.NET Core transaction contracts (`docs/api/store-api.ts`).

## Acceptance Criteria

1. Operators can create, edit, duplicate, and manage multiple templates for **Retail Tax Receipts** (`sales_invoice`) and **Purchase Invoices** (`purchase_invoice`).
2. Operators can compose product display names by selecting and ordering available `ItemEntity` fields with configurable separators and clean empty-value handling.
3. Operators can show, hide, reorder, align, and relabel supported item table columns per document type without exposing unsupported fields.
4. Operators can configure visibility and ordering of supported header, financial summary, and footer sections without altering financial calculations.
5. Operators can live-preview all template changes in a split-pane designer using representative document data without creating a transaction.
6. Templates can be associated with workstation-local printer configurations (`selectedPrinter`, `paperSize`/`paperWidth`, `orientation`, `margins`, `copies`) independently of template layout settings.
7. Two workstations can render and print the same document type with different templates and paper formats (e.g., 80mm thermal vs. A4).
8. Newly created sales and purchase line items capture product display snapshots so reprinting historical documents is unaffected by subsequent product edits; legacy records fall back cleanly to `itemName`.
9. On-screen preview, PDF export, and printed output are driven by the same template schema and shared rendering rules.
10. Arabic RTL and English LTR layouts are supported across both the designer UI and rendered documents, using `AppLocalizations` with zero hardcoded user-facing strings.
11. The document type registry and template schema allow adding future document types without redesigning the designer or renderer.
12. Unimplemented document types and unavailable fields are not exposed as active options.
13. `flutter analyze` reports no new issues and `flutter test` passes, including unit tests for template schema/versioning, product name composition, snapshot immutability, and renderer/widget tests.
