# Запуск сайта на этом компьютере с ключами из secrets.json.
Set-Location $PSScriptRoot
if (-not (Test-Path secrets.json)) { Copy-Item secrets.example.json secrets.json }
flutter run -d chrome --dart-define-from-file=secrets.json
