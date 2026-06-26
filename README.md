# Vantage P0

Flutter prototype scaffold for the Vantage prediction-market replay flow.

The prototype keeps the generative UI boundary explicit: the backend returns a typed
`DashboardSpec` JSON payload, and Flutter renders only approved component specs.

## Structure

- `lib/design` contains Vantage theme tokens.
- `lib/data` loads bundled demo assets.
- `lib/models` contains typed market, series, event, analog, and dashboard specs.
- `lib/render` maps typed specs to approved Flutter components.
- `lib/screens` contains the list/detail golden path shell.
- `lib/widgets` contains reusable Vantage components.
- `backend` contains the tiny stateless `/agent` prototype.

## Local setup

Install Flutter and Node.js 20 or newer, then fetch Flutter dependencies:

```sh
flutter pub get
```

Start the local agent backend in one terminal:

```sh
cd backend
npm test
npm start
```

Run the Flutter prototype in another terminal:

```sh
flutter run -d chrome
```

The app expects the backend at `http://127.0.0.1:8787`. With both processes
running, the market list, market detail replay, and Ask/agent overlay and analog
flows work against the bundled seed data.

Useful checks:

```sh
flutter analyze
flutter test
cd backend && npm test
```

## Updating Seed Markets

The prototype is data-driven from the JSON files in `assets/`:

- `markets.json` defines each market, including `id`, `title`, `category`,
  `status`, `resolution`, `probabilitySeriesId`, and ordered `eventIds`.
- `series.json` defines probability series and optional external comparison
  series. Each supported market needs a probability series referenced by
  `probabilitySeriesId`.
- `events.json` defines market-specific replay annotations. Add relevant
  comparison series to an event's `seriesIds`; the app and backend use those
  IDs as the first overlay candidates for that market.
- `analogs.json` defines curated resolved-market comparisons. If a market has
  no external event-linked series, the backend can overlay an analog market's
  probability series as a seeded comparison.

When adding or changing a market, keep references consistent across all four
files: market `eventIds` must exist in `events.json`, event `seriesIds` must
exist in `series.json`, and analog target markets must exist and have usable
probability series. Run `flutter test` and `cd backend && npm test` after
editing seed data; both suites validate these relationships across multiple
market categories.
