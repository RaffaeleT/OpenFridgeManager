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

- **Framework**: [Flutter](https://flutter.dev/)
- **UI**: Material Design
- **Storage**: local, on-device
- **Sync**: the user's own Google Drive — no external backend
- **Product data**: [Open Food Facts](https://world.openfoodfacts.org/)
- **Platform**: Android first (targeted first release: 2026-08-12), other platforms to follow

## Roadmap

- 🍳 **Recipe suggestions** based on what's in your pantry, prioritizing ingredients that are close to expiring. Recipes can come from curated sources or from a personal RAG (e.g., a recipe collection kept in your own Google Drive).
- 🛒 **Shopping list**
- 🎙️ **Voice control** for adding and removing items
- 🧾 **Add items by scanning a receipt**

## Project status

OpenFridgeManager is currently in the design phase. See [`docs/housekeeping.md`](docs/housekeeping.md) for the working notes behind this README, and [`docs/adr/`](docs/adr) for architecture decision records.

To set up a development machine from scratch (Flutter SDK, Android toolchain, Google Cloud project, Open Food Facts), follow [`docs/dev-environment.md`](docs/dev-environment.md).
