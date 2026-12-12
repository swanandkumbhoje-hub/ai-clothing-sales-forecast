$ErrorActionPreference = 'Stop'
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter is not installed or not on PATH. Install Flutter and Android Studio, then reopen this terminal.'
}
if (-not (Test-Path 'android')) {
  $temp = Join-Path $env:TEMP ('ai_clothing_android_' + [guid]::NewGuid().ToString('N'))
  flutter create --platforms=android --project-name ai_clothing_sales_forecast $temp
  if ($LASTEXITCODE -ne 0) { throw 'Could not generate Android platform files.' }
  Copy-Item (Join-Path $temp 'android') -Destination '.' -Recurse
  Remove-Item $temp -Recurse -Force
}
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed.' }
flutter build apk --release
if ($LASTEXITCODE -ne 0) { throw 'APK build failed. Review the Flutter error output.' }
Write-Host 'APK created at: build\app\outputs\flutter-apk\app-release.apk'
