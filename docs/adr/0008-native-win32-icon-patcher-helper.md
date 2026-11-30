# Use a Native Win32 Helper Executable for Custom App Icon Patching

Status: accepted

Windows desktop Admins need to replace the installed application's OS-level icon across the Taskbar, window chrome, File Explorer, Desktop, and Start Menu (`docs/specs/0009-custom-application-icon-changer.md`). Because a running Windows process holds an exclusive file lock on its own `.exe`, patching `bokrah_retailer.exe`'s embedded `IDI_APP_ICON` (resource ID `101`) requires an out-of-process updater that runs after the main process exits.

We decided to ship a small compiled C++/Win32 helper executable built alongside `windows/runner/` that waits on the parent PID, backs up `bokrah_retailer.exe`, patches `RT_GROUP_ICON` / `RT_ICON` via `BeginUpdateResource`/`UpdateResource`/`EndUpdateResource`, overwrites `{app}\app_icon.ico` when present, invokes `SHChangeNotify(SHCNE_ASSOCCHANGED, ...)`, and relaunches `bokrah_retailer.exe`.

## Considered Options

- **Detached PowerShell script with inline C# (`Add-Type`)**: Avoids a second build target, but spawning hidden PowerShell processes that compile inline C# to mutate an `.exe` frequently triggers Windows Defender / endpoint AV heuristics and fails under restricted PowerShell ExecutionPolicy or Constrained Language Mode on retail terminals.
- **Runtime `WM_SETICON` only**: Updates the running window title bar and active taskbar icon without restarting, but leaves File Explorer, Desktop, and Start Menu icons unchanged.
- **Shortcuts (`{app}\app_icon.ico`) only**: Updates Inno Setup's Desktop and Start Menu shortcuts (`installler/setup.iss`), but leaves `bokrah_retailer.exe` in File Explorer and the running window/taskbar icon unchanged.

## Consequences

- `windows/CMakeLists.txt` and `installler/setup.iss` must build and package the helper binary alongside `bokrah_retailer.exe`.
- Patching `bokrah_retailer.exe` on disk alters its binary hash and invalidates Authenticode digital signatures; this feature is intended for unsigned or internally distributed Windows builds.
- Because Inno Setup uninstalls and replaces `{app}` during an App Update (ADR-0001), the custom `.ico` must live in AppData support storage outside `{app}` so the app can detect and offer to re-apply it after an update.
- Already-pinned Windows Taskbar shortcuts may retain a cached OS icon until unpinned/repinned; we intentionally do not kill `explorer.exe`.
