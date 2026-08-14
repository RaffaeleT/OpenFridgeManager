# OpenFridgeManager

*Another fridge management app — but intelligent.*

OpenFridgeManager helps you keep track of what's in your fridge, freezer, pantry, and cellar, and warns you before food goes to waste. It focuses on three things most fridge-tracking apps get wrong: a genuinely fast UI, automatic product recognition, and an architecture that's ready for AI-assisted features.

## Why OpenFridgeManager?

- **Simplified UI** — a minimal, scan-first workflow that gets items in and out of your inventory in seconds, without heavy manual data entry.
- **AI-ready** — designed from the ground up to support AI-assisted features, starting with pantry-aware recipe suggestions (see [Roadmap](#roadmap)).
- **Automatic product recognition** — products are recognized automatically via the [Open Food Facts](https://world.openfoodfacts.org/) open database, so most items never need to be typed in by hand.

## Features

### Scan-first workflow
The same three floating action buttons are available on every screen, stacked above one another:
- **Add** (main FAB, `+`) — scan a product to add it to your inventory.
- **Set expiry** (secondary FAB, calendar icon, 70% size) — scan a product to recognize and set its expiration date.
- **Remove** (secondary FAB, `-`, 70% size) — scan a product to remove it from inventory.

While scanning, the top half of the screen shows the camera focus frame; the bottom half shows the recognized data, ready to review:
- A card with the product description and category tag(s).
- A card with a date picker for the expiration date.
- If the product was recognized automatically, both cards start locked (tap to edit); if it wasn't recognized, they open directly in edit mode.

### Expiry tracking
Every product carries a status, shown as a colored dot in list views:

| Status | Meaning | Color |
|---|---|---|
| Fresh / New | Just added, well within date | 🟢 Green |
| Expiring | Approaching its expiration date | 🟡 Yellow |
| Expired | Past its expiration date | 🔴 Red |

### Multiple storage locations
Items can be tracked across every place you store food, each with its own color for quick visual scanning:

| Location | Color |
|---|---|
| Fridge | Light blue |
| Freezer | Dark blue |
| Pantry | Light brown |
| Cellar | Dark brown |

### Open Food Facts categories
Products are tagged using Open Food Facts' own categories (dairy, meat & fish, produce, baked goods, and more), keeping tagging consistent with an open, community-maintained taxonomy instead of a proprietary one.

### Master/detail lists
List views stay compact: each row shows the product name plus a status dot and a location dot. Tapping a row opens the full detail screen for that product.

### Dashboards and filtering
- **Home** — the landing page, showing products that are expiring soon.
- **Overview** — summary tiles grouped by location and by status, for an at-a-glance read of your inventory.
- **Inventory** — the full product list, filterable by location, status, and category.

A navigation rail ties these pages together.

### Settings
- Manage the connected Google Drive account.
- Edit the status, category, and location lists.
- Opt in to automatically contribute newly added products back to Open Food Facts.

## Tech stack

- **Framework**: [Flutter](https://flutter.dev/) 3.47.x / Dart 3.13.x
- **UI**: Material 3, [go_router](https://pub.dev/packages/go_router) for navigation, [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) for state management
- **Storage**: local, on-device SQLite via [drift](https://pub.dev/packages/drift)
- **Sync**: the user's own Google Drive (`drive.appdata` scope, via [google_sign_in](https://pub.dev/packages/google_sign_in) and [googleapis](https://pub.dev/packages/googleapis)) — no external backend; see [ADR-04](docs/adr/0004-backup-drive-snapshot.md)
- **Barcode scanning**: [mobile_scanner](https://pub.dev/packages/mobile_scanner)
- **Expiry date OCR**: [google_mlkit_text_recognition](https://pub.dev/packages/google_mlkit_text_recognition)
- **Product data**: [Open Food Facts](https://world.openfoodfacts.org/) (read, and opt-in write via the [`openfoodfacts`](https://pub.dev/packages/openfoodfacts) package)
- **Platform**: Android first (targeted first release: 2026-08-12), other platforms to follow

## Project structure

```
lib/
  core/        # theme, router, cross-cutting utilities (e.g. Result type)
  data/        # drift database, DAOs, migrations, Drive backup/restore, OCR, repositories
  domain/      # entities and pure business logic (expiry status, inventory queries)
  features/    # one folder per screen/flow (home, overview, inventory, scan, settings, detail)
  l10n/        # generated localizations
  shared/      # widgets reused across features
test/          # mirrors lib/, one test file per unit under test
android/       # Android embedding (the only platform target so far)
docs/
  adr/         # architecture decision records — read these before changing schema, sync, status logic, or the OFF category mapping
  dev-environment.md   # full environment setup: Flutter/Android SDK, emulator, Open Food Facts
  drive-setup.md       # Google Cloud project / Drive API / OAuth client setup
  release.md           # Android release signing and its link to Google Drive OAuth
  housekeeping.md      # working notes and UX/UI requirements behind this README
```

## Building and running

Prerequisites: Flutter 3.47.x (with a matching Dart SDK), the Android SDK, and JDK 17. See [`docs/dev-environment.md`](docs/dev-environment.md) for a full from-scratch setup guide (Android Studio, emulator, PATH/environment variables).

```powershell
flutter pub get
flutter analyze
flutter test
flutter run                 # requires a connected device or emulator
flutter build apk --debug   # debug APK, signed with the debug key
flutter build apk --release # release APK — see docs/release.md before distributing one
```

### External prerequisites not yet configured in this repository

Two features depend on external accounts/projects that must be set up separately — the app runs and is usable without them, but these specific features will not work until configured:

- **Google Drive backup/restore** — needs a Google Cloud project with the Drive API enabled and OAuth clients registered (one per signing key: debug and release have different SHA-1 fingerprints). See [`docs/drive-setup.md`](docs/drive-setup.md) for the setup and [`docs/release.md`](docs/release.md) for what changes once you build a signed release.
- **Contributing new products to Open Food Facts** — an opt-in Settings feature that needs an [Open Food Facts](https://world.openfoodfacts.org/) account for authenticated writes. See [`docs/dev-environment.md` §9](docs/dev-environment.md#9-open-food-facts).

## Roadmap

- 🍳 **Recipe suggestions** based on what's in your pantry, prioritizing ingredients that are close to expiring. Recipes can come from curated sources or from a personal RAG (e.g., a recipe collection kept in your own Google Drive).
- 🛒 **Shopping list**
- 🎙️ **Voice control** for adding and removing items
- 🧾 **Add items by scanning a receipt**

## Project status

OpenFridgeManager's first release is in active development on Android. The core inventory workflow (scan-first add/remove/expiry, dashboards, Open Food Facts recognition, Google Drive backup/restore) is implemented and tested; see [`docs/adr/`](docs/adr) (index: [`docs/adr/README.md`](docs/adr/README.md)) for the architectural decisions behind the schema/sync design, the computed product status, the Open Food Facts category mapping, and the Drive backup strategy. [`docs/housekeeping.md`](docs/housekeeping.md) has the working notes and UX/UI requirements behind this README.

To set up a development machine from scratch (Flutter SDK, Android toolchain, Google Cloud project, Open Food Facts), follow [`docs/dev-environment.md`](docs/dev-environment.md). To produce and sign a release build, follow [`docs/release.md`](docs/release.md).
