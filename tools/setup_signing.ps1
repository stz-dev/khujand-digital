# One-time setup: a permanent signing key for the APK, so that a new build
# installs over the old one. Run it yourself; the key stays on your computer
# and in GitHub Actions secrets, never in the repository.
#
#   .\tools\setup_signing.ps1

$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:USERPROFILE '.khujand-signing'
$keystore = Join-Path $dir 'release.jks'
$passwordFile = Join-Path $dir 'password.txt'
$repo = 'stz-dev/khujand-digital'

$gh = (Get-Command gh -ErrorAction SilentlyContinue).Source
if (-not $gh) { $gh = 'C:\Program Files\GitHub CLI\gh.exe' }
$keytool = (Get-Command keytool -ErrorAction SilentlyContinue).Source
if (-not $keytool) { throw 'keytool not found: install a JDK.' }

New-Item -ItemType Directory -Force $dir | Out-Null
if (Test-Path $keystore) {
    if (-not (Test-Path $passwordFile)) { throw "Key exists but $passwordFile is missing." }
    $password = (Get-Content $passwordFile -Raw).Trim()
    Write-Host 'Using the existing key.'
} else {
    $bytes = New-Object byte[] 24
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $password = ([Convert]::ToBase64String($bytes)) -replace '[^A-Za-z0-9]', 'x'
    Set-Content -Path $passwordFile -Value $password -Encoding ascii
    & $keytool -genkeypair -keystore $keystore -storepass $password -keypass $password `
        -alias khujand -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=Khujand Digital'
    if ($LASTEXITCODE -ne 0) { throw 'keytool failed.' }
}

$encoded = [Convert]::ToBase64String([IO.File]::ReadAllBytes($keystore))
& $gh secret set ANDROID_KEYSTORE_BASE64 --repo $repo --body $encoded
if ($LASTEXITCODE -ne 0) { throw 'Could not save the secret. Run: gh auth login' }
& $gh secret set ANDROID_KEYSTORE_PASSWORD --repo $repo --body $password
if ($LASTEXITCODE -ne 0) { throw 'Could not save the secret.' }
& $gh workflow run build.yml --repo $repo
if ($LASTEXITCODE -ne 0) { Write-Host 'Start the build manually: GitHub -> Actions -> build -> Run workflow.' }

Write-Host ''
Write-Host "Done. Back up the folder $dir : without it you cannot update the app." -ForegroundColor Green
