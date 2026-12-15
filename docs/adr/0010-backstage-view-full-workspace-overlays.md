# Adopt Microsoft Office Backstage View for Full-Workspace Overlays

Status: accepted

## Context

Bokrah Retail is a Windows desktop-first, Arabic-first (RTL/LTR bilingual) retail POS and inventory application built on Fluent 2 / Material 3 surfaces (`HomeDesktopMenuBar`, `HomeDesktopTopBar`, `HomePage`).

Previously, clicking the operator's name/avatar in the top bar opened a compact `MenuAnchor` dropdown with nested Appearance/Language submenus and navigation links that switched the active workspace page (`selectedIndex`), replacing the operator's in-progress screen (for example an active Point of Sale cart or Purchase Invoice form). Meanwhile, app metadata opened a plain `AlertDialog`, and updates pushed a standalone route.

For desktop productivity and POS software, out-of-canvas account, store, preference, sync, and application management operations should not force cramped nested menus or destroy active workspace state.

## Decision

Adopt **Microsoft Office Backstage View** as Bokrah Retail's standard UI reference pattern for full-workspace overlay experiences:

1. **Reusable Core Component (`lib/app/core/widgets/views/app_backstage_view.dart`):**
   - Provide `AppBackstageView` and `showAppBackstageView` exported from `lib/app/core/widgets/widgets.dart`.
   - Use a declarative sealed entry model (`AppBackstageTab`, `AppBackstageAction`, `AppBackstageDivider`, `AppBackstageSectionHeader`) with automatic divider collapsing so conditionally hidden role/tier items never leave orphan separators.
   - Present overlays via a `PageRouteBuilder` with `maintainState: true` so the underlying workspace (POS cart, open forms, scroll state, sidebar visibility) remains completely alive in memory.
   - Dismiss immediately via the circular Back button at the top of the rail or the `Esc` key.

2. **Visual & Directional Rules:**
   - **Desktop (`>= 800px`):** Two-pane layout with a directional-start navigation rail (right edge in Arabic RTL, left edge in English LTR) using Bokrah's Deep Cobalt brand rail (`AppTheme.sidebarBackground`) with `AppTheme.actionBlue` active fill and `AppTheme.warmOrange` start-edge indicator pill, paired with a spacious `tokens['background']` content pane.
   - **High Contrast Mode:** Automatically adapts the rail to `tokens['surface']` with `tokens['text']` and crisp `tokens['border']` dividers so accessibility contrast requirements are preserved.
   - **Compact / Mobile (`< 800px`):** Adapts cleanly to a top Backstage bar + horizontal scrollable tab strip + content pane with zero horizontal overflow down to `360px`.

3. **In-Canvas vs. Out-of-Canvas Boundary:**
   - **Workspace (in-canvas):** Day-to-day retail operations (POS selling, sales history, purchase invoices, inventory catalog/warehouses/units/barcodes, chart of accounts, suppliers).
   - **Backstage (out-of-canvas):**
     - **Account & Store:** Account overview (active store & multi-store switching, live Appearance/Language toggles), My Profile, Store Profile.
     - **Administration (role-gated):** Users & Roles (`UsersPage(embedded: true)`), Currencies & Exchange Rates (`CurrenciesPage(showAppBar: false)`).
     - **Workstation & Data:** Settings & Appearance (`SettingsPage(embedded: true)`), Printers & Document Templates (`DocumentDesignerPage(embedded: true)`), Store Synchronization (`SyncStatusPage(showAppBar: false)`).
     - **System & Help:** Help & Keyboard Shortcuts (`KeyboardShortcutsContent` + interactive guided tour restart), App Information, Updates & Diagnostics (environment mode, API endpoint, platform, copyable diagnostic summary).
     - **Pinned Footer:** Add Store (when onboarding incomplete), Sign Out, or Sign In / Create Account (Guest).

4. **Unified Entry Points:**
   - Clicking the operator's username/avatar (`HomeUserAccountMenu`, key `header_user_menu_trigger`, and `header_guest_menu_trigger` in Guest mode) opens `HomeAccountBackstage` on the Account Overview tab.
   - Out-of-canvas shell triggers — `Ctrl+,`, top-bar `SyncStatusBadge`, update pill, desktop `File`/`Settings`/`Help` menu items (Profile, Store Profile, Sync, Settings, Printers & Templates, Currencies, Users & Roles, Updates, App Information), and the sidebar version footer — all route into `showHomeAccountBackstage(..., initialTabId: ...)` so active workspace state underneath is preserved.
   - The workspace sidebar stays focused strictly on day-to-day operational screens (Sales & Purchases, Accounting & Finance, Inventory & Operations) and does not duplicate Backstage account, settings, or administration items.
   - Guests land on a read-only Guest Overview with Sign In / Create Account actions, live Appearance & Language controls, Settings, Help & Shortcuts, and App Information & Diagnostics.

## Considered Options

- **Keep `MenuAnchor` dropdown + workspace page switching:** Familiar for simple web apps, but loses active workspace focus when checking settings/profile and creates nested submenu clutter on desktop.
- **Modal `Dialog` for account & settings:** Cramped on desktop for multi-tab forms like `StoreInfoPage` and `ProfilePage`, causing dialog-over-dialog stacking when opening date pickers or file pickers.
- **Full-window `Stack` inside `HomePage` only:** Couples Backstage strictly to `HomePage` instead of establishing a reusable full-workspace overlay standard across the entire app, and complicates focus trapping and `Esc` handling compared to a `PageRoute` with `maintainState: true`.

## Consequences

- Operators can inspect or update their profile, store settings, appearance, language, sync state, or app updates without losing their active POS or inventory screen underneath.
- Future full-workspace overlays (for example, File/Print Backstage or Data Import/Export Backstage) can reuse `AppBackstageView` and `showAppBackstageView` directly for consistent desktop ergonomics.
- Embedded views rendered inside Backstage (`StoreInfoPage(embedded: true)`, `AppUpdateScreen(showAppBar: false)`, `ProfilePage(showAppBar: false)`, `SettingsPage(embedded: true)`, `SyncStatusPage(showAppBar: false)`) stay reusable both inside Backstage and on their standalone routes.
