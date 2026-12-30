# Windows PowerShell version of setup_android.sh
Set-Location (Join-Path $PSScriptRoot '..')
if (!(Test-Path android)) {
  flutter create --platforms=android --org com.mr1 --project-name mr1_native _scaffold
  Copy-Item -Recurse _scaffold/android android
  Remove-Item -Recurse -Force _scaffold
}
$m = 'android/app/src/main/AndroidManifest.xml'
$t = Get-Content $m -Raw
if ($t -notmatch 'android.permission.INTERNET') { $t = $t -replace '<application', ('<uses-permission android:name="android.permission.INTERNET"/>' + "`n    <application") }
$t = $t -replace 'android:label="[^"]*"', 'android:label="MR1"'
Set-Content $m $t
flutter pub get
Write-Host 'Ready. Now run: flutter build apk --release'
