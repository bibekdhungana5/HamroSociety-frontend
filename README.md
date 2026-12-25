# Hamro Society app

Flutter app for the Hamro Society backend.

## Run
1. Start the backend on port 8080.
2. Start an emulator: `flutter emulators --launch hamro_phone`
3. `flutter run`

Other ways to run:
- **Real phone, same Wi-Fi:** `flutter run --dart-define=BASE_URL=http://YOUR-PC-IP:8080`
- **Browser (uses less memory):** `flutter run -d chrome --web-port 5173`. The backend allows only this port.

With `app.mail.enabled=false`, the backend prints the 6-digit codes in its console.

## Folders
- `config/` base URL, theme, routes, text formats, form checks
- `models/` data classes
- `services/` API calls, one file per module
- `providers/` login state, notification count, loading state of lists and pages
- `screens/` one folder per module
- `widgets/` shared cards, buttons, inputs and lists

## Check
`flutter analyze` and `flutter test`
