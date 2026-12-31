# Creates the key that signs uploads to Google Play. Run it once, yourself:
#   powershell -ExecutionPolicy Bypass -File tool/create_upload_key.ps1
# Keep the .jks file and its password backed up somewhere safe and private.
param([string]$KeyFile = "$HOME\islamy-upload.jks")
$ErrorActionPreference = 'Stop'
$properties = Join-Path $PSScriptRoot '..\android\key.properties'
if (Test-Path $KeyFile) { throw "$KeyFile already exists. It was left unchanged." }
if (Test-Path $properties) { throw "android/key.properties already exists. It was left unchanged." }

$keytool = @(
    "$env:JAVA_HOME\bin\keytool.exe",
    "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe",
    (Get-Command keytool -ErrorAction SilentlyContinue).Source
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $keytool) { throw 'keytool was not found. Install Android Studio or set JAVA_HOME.' }

function Read-Secret($prompt) {
    $secure = Read-Host $prompt -AsSecureString
    [Runtime.InteropServices.Marshal]::PtrToStringBSTR(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
}
$password = Read-Secret 'New key password (letters and digits, 12 or more)'
if ($password -notmatch '^[A-Za-z0-9]{12,}$') { throw 'Use at least 12 letters and digits.' }
if ($password -cne (Read-Secret 'Repeat the password')) { throw 'The passwords differ.' }

# Passed through the environment so it never shows in the process list.
$env:ISLAMY_KEY_PASSWORD = $password
try {
    & $keytool -genkeypair -keystore $KeyFile -storetype PKCS12 -alias upload `
        -keyalg RSA -keysize 4096 -validity 10000 -dname 'CN=Islamy' `
        -storepass:env ISLAMY_KEY_PASSWORD -keypass:env ISLAMY_KEY_PASSWORD
    if ($LASTEXITCODE) { throw 'keytool failed.' }
} finally { Remove-Item Env:\ISLAMY_KEY_PASSWORD }

$lines = "storeFile=$($KeyFile -replace '\\', '/')", "storePassword=$password",
    'keyAlias=upload', "keyPassword=$password"
[IO.File]::WriteAllLines([IO.Path]::GetFullPath($properties), $lines)
Write-Host "Done. Back up $KeyFile and its password."
