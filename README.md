<div align="center">

<img src="assets/play_store/feature_graphic_1024x500.png" alt="Bokrah Retail — بكرة للمتاجر" width="100%" />

# Bokrah Retail — بكرة للمتاجر

**Arabic-first, bilingual (AR/EN) Point-of-Sale, Inventory, Barcode & Store Management app for Windows Desktop and Android.**

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%5E3.8.1-0175C2?logo=dart&logoColor=white)
![Platforms](https://img.shields.io/badge/Platforms-Windows%20%7C%20Android-243B70)
![Languages](https://img.shields.io/badge/Languages-Arabic%20(RTL)%20%7C%20English-F29D38)

</div>

---

## Overview

**Bokrah Retail (بكرة للمتاجر)** is a retail workspace built with Flutter for shops, supermarkets, consumer electronics stores, and multi-branch retailers. It ships as a **Windows desktop app** (with Inno Setup installer & auto-updates) and an **Android mobile app** (Google Play Store App Bundle).

### Key Features

- **Store Dashboard & KPIs** — Real-time overview of daily sales, active products, invoices, and low-stock alerts.
- **Inventory & Catalog Management** — Manage items, pricing, units, suppliers/companies, SKUs, and fast search.
- **Built-In Camera Barcode Scanner** — Instant product lookup and stock/invoice actions powered by `mobile_scanner`.
- **Invoices & Operations** — Create, track, and manage retail invoices and payment statuses.
- **Multi-Store & Role-Based Access Control (RBAC)** — Switch between branches and assign granular permissions (`Admin`, `Cashier`, `Inventory`, etc.).
- **Cloud Sync & Offline-Friendly Mock Mode** — Live API sync (`USE_MOCK_AUTH=false`) plus full offline mock mode for local development.
- **Arabic-First RTL & Theming** — Bilingual Arabic/English UI with Light, Dark, and High-Contrast themes built on [`bokrah_design_system`](https://github.com/Mahfoud-Sa/bokrah-design-system).

---

## Mobile Preview

<div align="center">
  <table>
    <tr>
      <td align="center"><img src="assets/play_store/phone/01_dashboard.png" width="210" alt="Dashboard" /><br/><sub><b>Dashboard</b></sub></td>
      <td align="center"><img src="assets/play_store/phone/02_inventory.png" width="210" alt="Inventory" /><br/><sub><b>Inventory</b></sub></td>
      <td align="center"><img src="assets/play_store/phone/03_barcode_scanner.png" width="210" alt="Barcode Scanner" /><br/><sub><b>Barcode Scanner</b></sub></td>
      <td align="center"><img src="assets/play_store/phone/04_invoices_team.png" width="210" alt="Invoices & Team" /><br/><sub><b>Invoices & Team</b></sub></td>
    </tr>
  </table>
</div>

---

## Tech Stack

- **Framework:** Flutter · Dart (`^3.8.1`) · Material 3
- **State Management:** `flutter_bloc` (Cubit) · `equatable`
- **Navigation & DI:** `go_router` · `get_it`
- **Storage & Networking:** `shared_preferences` · `http` · `pretty_http_logger`
- **Hardware & Files:** `mobile_scanner` · `file_picker` · `desktop_drop` · `image`
- **Design System:** [`bokrah_design_system`](https://github.com/Mahfoud-Sa/bokrah-design-system)

---

## Requirements

- **Flutter** (stable channel) with Windows desktop and/or Android toolchains enabled
- **Windows desktop builds:** Visual Studio 2022 with *"Desktop development with C++"* workload (+ Inno Setup 6 for local installer builds)
- **Android builds:** Android SDK + JDK 17/21

---

## Setup

`bokrah_design_system` is a **sibling path dependency**, not a pub.dev package. Place this repository exactly one intermediate directory away from `bokrah-design-system`:

```text
<workspace>/
├── bokrah-design-system/
│   └── packages/flutter/
└── ttemp/
    └── bokrahRetail/        <- this repo
```

Clone both repositories, then install dependencies:

```powershell
cd ttemp/bokrahRetail
flutter pub get
```

> If `flutter pub get` reports that `bokrah_design_system` does not exist, fix the directory layout rather than changing the path in `pubspec.yaml`.

---

## Running Locally

Mock auth and mock store data are **enabled by default**, so you can run the app offline with no backend required:

```powershell
# Windows desktop (mock mode)
flutter run -d windows

# Android device / emulator (mock mode)
flutter run -d android
```

To connect to the **real backend API**:

```powershell
flutter run -d windows --dart-define=USE_MOCK_AUTH=false
```

To target a custom API host:

```powershell
flutter run -d windows --dart-define=USE_MOCK_AUTH=false --dart-define=API_BASE_URL=https://your-api-host
```

VS Code / Cursor launch configurations are included in `.vscode/launch.json` (`F5` to launch either mock or real API mode).

---

## Verification

Run static analysis and unit/widget tests before committing or opening a PR:

```powershell
flutter analyze
flutter test
dart format lib test
```

---

## Build & Release

### Windows Desktop

Releases are automated via [`.github/workflows/official.yml`](.github/workflows/official.yml) on `v*` tags (or manual `workflow_dispatch`):

1. Clones `bokrah-design-system`
2. Builds `flutter build windows --release --dart-define=USE_MOCK_AUTH=false`
3. Packages an Inno Setup installer (`installler/setup.iss`)
4. Publishes a GitHub Release

Local release & installer build:

```powershell
flutter build windows --release --dart-define=USE_MOCK_AUTH=false
.\installler\build_installer.ps1
```

### Android (Google Play Store)

1. Place your upload keystore at `android/app/upload-keystore.jks` and create `android/key.properties` (both are gitignored):

   ```properties
   storePassword=<your-store-password>
   keyPassword=<your-key-password>
   keyAlias=upload
   storeFile=upload-keystore.jks
   ```

2. Bump the version in `pubspec.yaml` (e.g. `1.0.5+3`), then build the signed Play Store App Bundle:

   ```powershell
   flutter build appbundle --release --dart-define=USE_MOCK_AUTH=false
   ```

   Output: `build/app/outputs/bundle/release/app-release.aab`

3. **CI Secrets:** Signing credentials are stored in GitHub Actions repository secrets as:
   - `ANDROID_KEYSTORE_BASE64`
   - `ANDROID_KEYSTORE_PASSWORD`
   - `ANDROID_KEY_PASSWORD`
   - `ANDROID_KEY_ALIAS`

---

## Project Structure

```text
lib/
├── main.dart
└── app/
    ├── initialzation_dependencies.dart   # GetIt service locator registrations
    ├── config/                           # GoRouter routes, AppTheme, API config, l10n
    ├── core/                             # Guards, shared widgets, base use cases
    └── features/                         # Feature modules (data / domain / presentation)
assets/
├── icon/                                 # Default app icon (.png / .ico)
└── play_store/                           # Google Play icon, feature graphics & phone assets
```

`lib/app/features/items/` is the reference Clean Architecture feature implementation.

---

## Documentation

- [`AGENTS.md`](AGENTS.md) — Entry point for contributors and AI agents
- [`GLOSSARY.md`](GLOSSARY.md) — Domain vocabulary (read before naming new concepts)
- [`docs/adr/`](docs/adr/) — Architecture Decision Records
- [`docs/specs/`](docs/specs/) — Numbered feature specifications
- [`docs/agents/`](docs/agents/) — Coding conventions, architecture rules, testing & gotchas

---

## Contributing

1. Use **Conventional Commits** (`feat:`, `fix:`, `chore:`, etc.).
2. Keep one feature or fix per branch.
3. Never edit `bokrah_design_system` from inside this repository.
4. Ensure `flutter analyze` introduces **no new issues** and `flutter test` passes before opening a PR.
