# Run in PowerShell from the extracted `manabi_pet` folder.
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw "Flutter SDK was not found in PATH. Install Flutter before running this script."
}
flutter create --project-name manabi_pet --platforms=web,windows,android,ios .
if ($LASTEXITCODE -ne 0) { throw "flutter create failed" }
flutter pub get
if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed" }
dart format lib test
flutter analyze
if ($LASTEXITCODE -ne 0) { throw "flutter analyze failed" }
flutter test
if ($LASTEXITCODE -ne 0) { throw "flutter test failed" }
Write-Host "Project setup complete. Run: flutter run -d chrome"
