# Запуск приложения на этом компьютере с ключом Gemini из secrets.json.
Set-Location $PSScriptRoot
if (-not (Test-Path secrets.json)) { Copy-Item secrets.example.json secrets.json }
flutter run -d chrome --dart-define-from-file=secrets.json --dart-define-from-file=config/public.json
