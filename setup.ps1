# IVF CARE demo – one-time setup (Windows PowerShell). Safe to re-run.
# Generates the web/ and android/ platform folders for YOUR Flutter version.
# `flutter create .` only adds missing files – lib/, test/ and pubspec.yaml are kept.
$ErrorActionPreference = "Stop"
flutter --version
flutter create --platforms=web,android --project-name ivf_care --org com.demo.ivfcare .
if (Test-Path "test\widget_test.dart") { Remove-Item "test\widget_test.dart" }   # generated counter-app test, not used
$manifest = "android\app\src\main\AndroidManifest.xml"
if (Test-Path $manifest) { (Get-Content $manifest) -replace 'android:label="ivf_care"', 'android:label="IVF CARE"' | Set-Content $manifest }
$index = "web\index.html"
if (Test-Path $index) { (Get-Content $index) -replace '<title>ivf_care</title>', '<title>IVF CARE – Fertility &amp; Embryology ERP (Demo)</title>' | Set-Content $index }
flutter pub get
Write-Host ""
Write-Host "Done. Run:  flutter run -d chrome    or    flutter run -d <android-device-id>"
