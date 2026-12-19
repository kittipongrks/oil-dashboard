# Fuel Tracker Thailand

A Thai retail fuel price tracker built with Flutter. It loads prices from **Kapook Gas Price** (`gasprice.kapook.com`), normalizes them into one model, and compares brands in a dark fintech-style dashboard.

**No database is used.** Prices come from the Kapook page, live in memory, and the latest board plus small settings are cached with SharedPreferences.

## Features

- **Dashboard** — latest prices, fuel type filter, brand badges, last updated date, pull-to-refresh, loading / empty / error states, brand status cards with source URL and error reason.
- **Brand Comparison** — pick a fuel type, see brands sorted from cheapest to most expensive, price difference vs the cheapest, and a clear list of unavailable brands (offline or not offered).
- **Price History** — reads real history from the data source. Kapook publishes the latest prices only, so the screen shows its empty state with an explanation. No values are generated.
- **Settings** — Thai / English language, favorite brands, auto-refresh toggle and interval (15 / 30 / 60 minutes or manual), local cache info and clear-cache action, data source list.
- **Offline fallback** — if the source fails, the last saved price board is shown with a "Showing saved prices" banner.

## Tech stack

| Concern | Package |
| --- | --- |
| State management | `flutter_riverpod` 3.5 |
| HTTP | `dio` 5.11 |
| HTML parsing | `html` 0.15 |
| Local cache and settings | `shared_preferences` 2.5 |
| Charts | `fl_chart` 1.3 |
| Navigation | `go_router` 18.2 |
| Date and number formatting | `intl` 0.20 |
| UI library | `material_ui` (Flutter 3.50 default Material library) |

Built and checked with Flutter 3.50.3 (stable) and Dart 3.14.3.

## Architecture

Clean Architecture with four layers plus a services layer:

```
lib/
  core/                 constants, error handling, Dio factory, theme, localization, formatters
  domain/
    entities/           Brand, FuelType, FuelPrice, ProviderResult, PriceBoard,
                        PriceHistoryPoint, HistoryQuery, AppSettings, CacheInfo, ComparisonResult
    repositories/       FuelPriceRepository, SettingsRepository (contracts)
    usecases/           GetLatestPricesUseCase, GetPriceHistoryUseCase, ComparePricesUseCase
  data/
    datasources/        KapookApiClient (HTTP client)
    parsers/            KapookParser (pure HTML parser, unit tested)
    adapters/           FuelPriceProvider contract + KapookAdapter
                        + ProductMapper (Kapook product name -> FuelType)
    repositories/       FuelPriceRepositoryImpl, SettingsRepositoryImpl
  services/             CacheService (SharedPreferences)
  presentation/
    providers/          Riverpod providers, SettingsController, PriceBoardController, historyProvider
    router/             GoRouter with StatefulShellRoute (4 tabs)
    screens/            Dashboard, Comparison, History, Settings, Shell
    widgets/            PriceCard, ProviderStatusCard, PriceHistoryChart, pills, state views
```

Patterns used:

- **Repository pattern** — the domain depends only on `FuelPriceRepository` and `SettingsRepository`.
- **Adapter pattern** — `KapookAdapter` implements `FuelPriceProvider` and maps the page into the unified `FuelPrice` model, one `ProviderResult` per brand.
- **Dependency injection** — Riverpod providers wire the client, adapter, repository and use cases.
- **Centralized error handling** — Dio errors are mapped to `AppException` types, then to a serializable `Failure` with a `FailureType` that the UI translates.
- **Response normalization** — `ProductMapper` maps Kapook product names to `FuelType`.

## Data source: Kapook Gas Price

One public page provides every brand. The endpoint is defined in `lib/core/constants/api_endpoints.dart`:

- URL: `http://gasprice.kapook.com/gasprice.php` (answers with a 301 redirect to `https://gasprice.kapook.com/gasprice.php`, which serves the page; Dio follows redirects).
- Method: `GET`, no API key, no credentials.
- **Web note:** the Kapook page sends no `Access-Control-Allow-Origin` header, so a browser cannot read it directly. Mobile builds are not affected. For the Chrome / web build, start the local helper in a second terminal (it adds the CORS header):

```bash
dart run tool/kapook_proxy.dart          # http://127.0.0.1:8787/
flutter run -d chrome
```

  The web build calls `http://127.0.0.1:8787/` by default. To use another address, pass `--dart-define=KAPOOK_PROXY_URL=http://127.0.0.1:<port>/`. Without the proxy, the web build shows the "Cannot load prices" error.

Verified page structure (captured live on 2026-12-19, fixture: `test/fixtures/kapook_gasprice_th.html`):

```html
<h2 class="text-lg ...">อัปเดตราคาน้ำมันล่าสุด <!-- -->19 ธันวาคม 2569</h2>

<section id="brand-ptt" ...>
  <ul>
    <li>
      <div class="min-w-0 flex-1">
        <p class="truncate text-sm ...">แก๊สโซฮอล์ 95</p>
      </div>
      <div class="shrink-0 text-right">
        <p class="text-xl font-bold ...">38.19</p>
      </div>
    </li>
  </ul>
</section>
```

How the parser reads it:

- Update date: first `h2.text-lg` that contains `อัปเดตราคาน้ำมันล่าสุด`, e.g. `19 ธันวาคม 2569`. The year is a Buddhist-era year (`2569` = `2026` CE) and is converted. Thai full and short month names are supported. If the heading is missing, the request day is used.
- Brands: sections `#brand-<section>`. Kapook sections and app brands:

| App brand id | Kapook section | Brand |
| --- | --- | --- |
| `ptt` | `brand-ptt` | PTT / ปตท. |
| `bangchak` | `brand-bcp` | Bangchak / บางจาก |
| `shell` | `brand-shell` | Shell / เชลล์ |
| `caltex` | `brand-caltex` | Caltex / คาลเท็กซ์ |
| `irpc` | `brand-irpc` | IRPC / ไออาร์พีซี |
| `pt` | `brand-pt` | PT / พีที |
| `pure` | `brand-pure` | Pure / เพียว |
| `susco` | `brand-susco` | Susco / ซัสโก้ |
| `suscodealers` | `brand-suscodealers` | Susco Dealers / ซัสโก้ ดีลเลอร์ |

- Rows: `ul > li` inside each section. Name from `.min-w-0.flex-1 > p.truncate`, price from `.shrink-0.text-right > p.text-xl`.
- The page lists 65 prices across 9 brands (PTT 11, Bangchak 8, Shell 7, Caltex 7, IRPC 3, PT 6, Pure 5, Susco 6, Susco Dealers 6).
- Verified product names are mapped in `ProductMapper`: `แก๊สโซฮอล์ 95`, `แก๊สโซฮอล์ 91`, `แก๊สโซฮอล์ E20`, `แก๊สโซฮอล์ E85`, `แก๊สโซฮอล์ 95 พรีเมียม`, `แก๊สโซฮอล์ 99 พรีเมียม`, `เบนซิน 95`, `ดีเซลพรีเมียม`, `ดีเซล B7`, `ดีเซล B20`, `แก๊ส NGV`, Bangchak names (`... S EVO`, `ไฮ พรีเมียม 98 พลัส`, `ไฮ พรีเมียม ดีเซล พลัส`, `ไฮดีเซล S`), and Shell names (`เชลล์ ฟิวเซฟ ...`, `เชลล์ วี-เพาเวอร์ ...`). Unknown product names are skipped, never guessed.
- **History:** the page shows only the latest update date and current prices. It has no past data, so `fetchHistory` returns an empty list and makes no request. The History screen explains this.
- The app makes one HTTP request per refresh for all brands. The page is Thai only; the app translates fuel labels and UI text to English.

### Adding a new source

1. Add its verified endpoint to `ApiEndpoints`.
2. Create an API client in `data/datasources/`.
3. Create a parser in `data/parsers/` and add product mappings to `ProductMapper`.
4. Implement `FuelPriceProvider` in `data/adapters/`.
5. Register the adapter in `fuelPriceRepositoryProvider` in `presentation/providers/app_providers.dart`.

## No database

- No SQLite, MySQL, PostgreSQL, Firestore, Supabase or MongoDB.
- `CacheService` stores only two values in SharedPreferences:
  - `fuel_tracker.board.v2` — latest normalized price board (JSON) and its save time.
  - `fuel_tracker.settings.v2` — language, favorite brands, refresh preferences.
- History is loaded live from the data source. No historical values are generated or interpolated.

## Setup and run

Requirements: Flutter 3.50 or newer (stable) with Dart 3.14 or newer.

```bash
flutter pub get
flutter run
```

No API keys or environment variables are needed. The app has no secrets.

Useful commands:

```bash
flutter analyze                      # static analysis
flutter test                         # unit and widget tests
dart run tool/live_api_check.dart    # live check of the Kapook page (direct request)
dart run tool/kapook_proxy.dart      # local CORS helper for the web build
flutter build apk --release          # Android build (needs a working Android SDK)
```

## Tests

39 tests cover:

- **Parser** (`test/data/parsers/kapook_parser_test.dart`) — real captured Kapook page: update date with Buddhist-era conversion, all 9 brand sections, product names and prices, Thai short month names, missing sections, missing date, empty page.
- **Product mapping** (`test/data/product_mapper_test.dart`) — standard, Bangchak and Shell product names, whitespace/case tolerance, unknown products.
- **Adapter** (`test/data/adapters_test.dart`) — real page fixture through `KapookApiClient` with a fake Dio adapter: one GET request, 9 brand results, normalized prices, source name and URL, fallback date, empty history without requests, error handling.
- **Repository** (`test/data/fuel_price_repository_test.dart`) — mocked sources and mocked SharedPreferences: merge, failure capture, cache save, cache fallback, total failure, history routing, cache clear.
- **Use case** (`test/domain/compare_prices_usecase_test.dart`) — cheapest-first sorting, differences, unavailable brands, tie-breaks.
- **Widgets** (`test/widget/`) — dashboard data/error/retry states, comparison ordering and unavailable reasons, history chart stats and empty state, English ↔ Thai switching.

## Known limitations

- Kapook does not publish price history. The History screen shows only its empty state.
- Product names on Kapook are Thai only. English UI shows translated fuel labels, but the product name line stays as published.
- The update date on Kapook has no time of day; prices use the date at 00:00.
- If Kapook changes its HTML classes or section ids, the parser fails with a read error (`errorParse`) and the app falls back to cached prices.
- The web build needs the local CORS helper (`tool/kapook_proxy.dart`). Public CORS relays could not reach the Kapook page during testing.
- On the build machine, `flutter doctor` reports the Android SDK path contains spaces, so an APK build could not be run there. `flutter analyze` and `flutter test` pass.

## Disclaimer

Prices are for reference only. Data belongs to Kapook (`gasprice.kapook.com`) and its original sources.
