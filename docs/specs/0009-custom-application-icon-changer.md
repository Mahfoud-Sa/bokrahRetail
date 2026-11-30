# Custom Application Icon Changer (Windows Desktop)

## Problem

Windows desktop operators cannot personalize the application's OS-level icon from within Bokrah Retail. Today the app always displays the bundled `app_icon.ico` embedded in `bokrah_retailer.exe` (`IDI_APP_ICON`, ID `101`) and copied to `{app}\app_icon.ico` by `installler/setup.iss`.

## Goal

Allow authenticated **Admin** operators on Windows to upload a custom image (`.png`, `.jpg`, `.jpeg`, or `.ico`), preview the processed square icon, apply it across the Windows shell (Taskbar, window chrome, File Explorer, Desktop, and Start Menu) via a safe restart, reset back to the default icon at any time, and recover the custom icon after an **App Update**.

## Scope & Domain Boundaries

- **Workstation-local preference**: The **Custom App Icon** is stored locally on the Windows machine in AppData support storage (`path_provider`). It is independent of the **Store Profile** and is not synced to the backend.
- **Windows only**: On non-Windows targets (Android, iOS, macOS, Linux), the App Icon customization section is not rendered.
- **Access control**:
  - Introduce a dedicated `/settings` route consolidating appearance & personalization (theme, language, and Windows App Icon).
  - `/settings` itself remains accessible to all user tiers (**Guest** and all **Operators**) for theme and language preferences.
  - The **Custom App Icon** section (upload, apply, reset, and post-update re-apply prompt) is visible and enabled **only** for authenticated **Admin** operators on Windows.

## Functional Requirements

### 1. Settings UI & In-App Upload
- Add a `/settings` page accessible from the main navigation/header.
- Within the Windows Admin-only **Custom App Icon** section:
  - **Drag-and-drop upload zone** (`desktop_drop`) accepting a single image file from Windows File Explorer.
  - **File picker fallback** (`file_picker`) when clicking the upload zone.
  - **Supported formats**: `.png`, `.jpg`, `.jpeg`, `.ico`.
  - **Max file size**: 10 MB. Oversized or unsupported files show an immediate localized error message without altering the current selection.
  - **Live square preview**: Renders the exact processed square icon (including transparent padding for non-square images) before the Admin confirms.
  - **Reset to Default**: Restores the default icon directly from the bundled `assets/icon/app_icon.ico` asset (always available, independent of any cached backup).
  - **Pinned Taskbar hint**: Display a subtle localized note that icons already pinned to the Windows Taskbar may require unpinning and repinning if Windows retains a cached thumbnail.
  - **In-app brand surfaces**: When a **Custom App Icon** is active, the home page header (desktop top bar and compact app bar) and sidebar brand logo header display the active custom icon instead of the default icon, reverting when reset to default.
  - Full Arabic RTL and English localization (no hardcoded user-facing strings).

### 2. Image Processing & `.ico` Encoding
- **Raster inputs (`.png`, `.jpg`, `.jpeg`)**:
  - Decode using the `image` package.
  - Contain/pad non-square images onto a transparent square canvas (no cropping).
  - Encode a **multi-size `.ico`** containing `16×16`, `32×32`, `48×48`, and `256×256` frames so Windows renders sharply across Taskbar, Desktop, and File Explorer.
- **`.ico` inputs**:
  - Validate the `.ico` header/entries and pass valid `.ico` files through directly.
- **Local storage**:
  - Save the active custom `.ico` and metadata (applied app version / `.exe` hash, last helper status) inside the app's AppData support directory (`getApplicationSupportDirectory()`), outside `{app}`.

### 3. Safe Patching, Restart & Failure Recovery
- **Confirmation dialog**: Clicking **Apply** or **Reset to Default** shows a localized modal dialog informing the Admin that Bokrah Retail will briefly restart to apply the system-level icon update.
- **Pre-flight writability check**: Before exiting, Flutter verifies write access to the install directory (`{app}`). If read-only (e.g., manually installed under `C:\Program Files\` without elevation), abort before exiting and show a clear localized error explaining that administrator privileges or a user-directory install is required.
- **Clean shutdown**: Flush `SharedPreferences` and cleanly close `AppDatabase` (Drift) before spawning the helper and exiting via `exit(0)`.
- **Native Win32 helper executable** (see `docs/adr/0008-native-win32-icon-patcher-helper.md`):
  - Small C++/Win32 binary compiled alongside `windows/runner/` and packaged by `installler/setup.iss`.
  - Invoked detached with parent PID, target `.exe` path, target `.ico` path, optional `{app}\app_icon.ico` path, and status file path.
  - Waits for the parent PID to exit (`OpenProcess` + `WaitForSingleObject`, up to 10s).
  - Backs up `bokrah_retailer.exe` to a temporary `.bak` file before calling `BeginUpdateResource` / `UpdateResource` (replacing `RT_GROUP_ICON` `IDI_APP_ICON` / ID `101` and its `RT_ICON` entries) / `EndUpdateResource`. Restores `.bak` on any failure and deletes `.bak` on success.
  - Overwrites `{app}\app_icon.ico` when present so Inno Setup Desktop, Start Menu, and Add/Remove Programs icons stay in sync.
  - Calls `SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr)` (never kills `explorer.exe`).
  - Writes success/error status to the AppData status file and **always relaunches** `bokrah_retailer.exe`.
  - On next launch, Flutter reads and clears the status file, surfacing any patch error to the user.
- **Debug & Release**: Allowed in both debug (`flutter run -d windows`) and release Windows builds for local testing.

### 4. Persistence Across App Updates
- Because `installler/setup.iss` uninstalls and replaces `{app}` on every **App Update**, `{app}\bokrah_retailer.exe` and `{app}\app_icon.ico` revert to the default icon after updating.
- On launch (Windows, authenticated **Admin**), if a custom `.ico` exists in AppData and the installed `.exe` version/hash no longer matches the last applied state, display a **non-blocking banner/prompt** offering **Re-apply & Restart** (or dismiss/reset) rather than restarting automatically on startup.

## Dependencies

- Existing: `file_picker`, `path_provider`, `shared_preferences`.
- New (approved): `desktop_drop`, `image`.

## Acceptance Criteria

- `/settings` renders theme and language controls for all users (Arabic RTL and English), and shows the **Custom App Icon** section only to authenticated **Admin** operators on Windows.
- Dragging or picking a `.png`/`.jpg`/`.jpeg` (≤ 10 MB) renders an accurate transparent-padded square preview and produces a valid multi-size `.ico` (16/32/48/256).
- Unsupported formats or files > 10 MB display a localized error without crashing or mutating state.
- Confirming **Apply** cleanly closes local storage, patches both `bokrah_retailer.exe` (`IDI_APP_ICON` / `101`) and `{app}\app_icon.ico`, refreshes shell icons via `SHChangeNotify`, and relaunches the app with the new icon.
- Confirming **Reset to Default** restores `assets/icon/app_icon.ico` and clears the active custom icon state.
- A read-only install directory is caught by the pre-flight check without exiting the app; any helper failure rolls back `bokrah_retailer.exe` from `.bak`, relaunches the app, and surfaces the error on next startup.
- After an **App Update** overwrites `{app}`, an Admin sees a non-blocking prompt to re-apply the saved custom icon from AppData.
- `flutter analyze` adds no new issues and `flutter test` passes, including unit tests for image validation/conversion and widget tests for `/settings` access control and preview states.
