# Document Rendering Pipeline, Template Storage, and Historical Snapshots

Status: accepted

## Context

Bokrah Retail currently has no printing, PDF generation, or shared document rendering architecture (`bokrah-document-designer-discovery.md`). **Retail Tax Receipts** (`SaleReceiptDialog`), **Purchase Invoices** (`PurchaseInvoiceDetailsDialog`), and the store setup preview (`RetailReceiptPreview`) are separate, hardcoded Flutter dialogs with no physical paper sizing (A4 vs. 80mm thermal), no bundled Arabic PDF fonts, and no way to customize layout or bind different printers/templates per workstation (`docs/specs/0012-document-designer-and-template-management.md`).

Additionally, `SaleLineItemEntity` and `PurchaseInvoiceLineEntity` currently snapshot only `itemId`, `itemName`, `barcode`, `quantity`, and unit price/cost (plus `unitSnapshot` on purchases), which is insufficient to guarantee immutable historical reprints when templates compose display names from `ItemEntity` attributes.

## Decision

1. **Presentation-Only ViewModel + Versioned Template Schema (`lib/app/features/document_designer/`):**
   - Introduce a read-only `PrintableDocument` view model assembled by per-type mappers (`SaleDocumentMapper`, `PurchaseDocumentMapper`) from persisted entities and `StoreEntity`. Financial calculations remain exclusively in `PosCalculator` and `PurchaseCalculator`.
   - Define a versioned, JSON-serializable `DocumentTemplate` schema (`schemaVersion: 1`) paired with a `DocumentTypeRegistry` so new document types plug in declaratively without modifying the core renderer or designer shell.

2. **Unified PDF/Print Stack with Shared Layout Rules (`pdf` + `printing` + Bundled Arabic Fonts):**
   - Adopt the Dart `pdf` package for generating physical-dimension documents (A4, A5, 80mm/58mm thermal roll widths, configurable margins and orientation) and the `printing` package for Windows OS printer enumeration, direct spooler printing, and PDF export/sharing.
   - Bundle an Arabic-capable TrueType font family (e.g., Cairo or IBM Plex Sans Arabic Regular + Bold) in `assets/fonts/` so Arabic RTL text shaping and mixed AR/EN numerals render identically in PDF and print outputs.
   - Drive both the interactive Flutter live preview widget (`DocumentPreviewWidget`) and the PDF generator (`PdfDocumentRenderer`) from the same `DocumentLayoutSpec` / `DocumentTemplate` interpretation rules so preview and printed output stay aligned while keeping designer edits instantaneous.

3. **Store-Scoped Templates vs. Workstation-Local Printer Bindings:**
   - Persist **Document Templates** scoped to the active store (`doc_templates_store_<storeId>` in `SharedPreferences` behind a `DocumentTemplateRepository` interface, matching `SyncOutboxLocalDataSource` and ready to migrate to Drift per ADR-0006 or cloud sync per spec 0008 without changing domain/presentation layers).
   - Persist **Printer Configurations** and **Workstation Document Bindings** (`workstation_printer_configs_v1`, `workstation_doc_bindings_v1`) locally per workstation in `SharedPreferences`, intentionally **never** synced across computers because installed OS printer names and paper rolls are hardware-specific.

4. **Immutable Line-Item Product Display Snapshots:**
   - Extend `SaleLineItemEntity` / `SaleLineItemModel` and `PurchaseInvoiceLineEntity` / `PurchaseInvoiceLineModel` with an optional nullable `productSnapshot` (`LineItemProductSnapshot?`) capturing the available `ItemEntity` attributes (`subname`, `popularNames`, `company`, `brand`, `shortDescription`, `fullDescription`, `manufactureYear`, `colors`, `size`) at transaction creation time.
   - Existing persisted sales/purchase JSON records without `productSnapshot` deserialize cleanly with `productSnapshot == null` and fall back to `itemName` and `barcode`.

## Considered Options

- **Render live preview via `printing`'s `PdfPreview` widget only**: Guarantees 100% pixel-identical preview and PDF output, but re-rasterizing a PDF on every keystroke/toggle/drag introduces noticeable latency on desktop and restricts interactive section highlighting. Using a lightweight Flutter preview driven by the exact same `DocumentTemplate` layout model—plus a one-click "PDF Preview / Export" verification action—gives instant WYSIWYG responsiveness and exact print fidelity.
- **HTML + WebView (`webview_flutter`) rendering**: Adds heavy platform WebView dependencies and inconsistent print-spooler control on Windows compared to pure Dart `pdf` + `printing`.
- **Raw ESC/POS thermal printing in Phase 1**: Requires USB/network/serial port management, printer-specific Arabic code-page handling, and bitmap rasterization. Windows print-spooler printing via `printing` with an 80mm PDF page width works immediately with any thermal printer that has a Windows driver, while leaving raw ESC/POS as a clean future `PrintTransport` extension.
- **Drift tables immediately (ADR-0006) vs. `SharedPreferences` behind Repository**: Storing templates as versioned JSON documents behind `DocumentTemplateRepository` avoids adding Drift schema migrations and `build_runner` churn in Phase 1 while keeping the storage swap to Drift/API a single datasource replacement later.

## Consequences

- **New dependencies required (approval gate):** Adds `pdf` and `printing` to `pubspec.yaml` and bundles `.ttf` Arabic/Latin font assets under `assets/fonts/` (small increase in Windows release installer size).
- **Windows-first printing:** Direct printing targets the Windows print spooler via `printing`; raw ESC/POS commands (e.g., cash drawer kick) are deferred to a future transport adapter.
- **Backward compatibility:** Adding optional `productSnapshot` to sales and purchase line models is strictly additive and non-breaking for existing `sales_list` and `purchase_invoices_list` JSON records.
- **Zero business-logic coupling:** `PosCalculator`, `PurchaseCalculator`, `ItemEntity`, and backend API contracts (`docs/api/store-api.ts`) remain unchanged.
