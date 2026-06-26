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

This workspace did not have the Flutter SDK on `PATH` when scaffolded. Once Flutter
is available, run:

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```
