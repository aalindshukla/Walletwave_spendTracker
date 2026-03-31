# PowerShell script to help set up Android SDK for Flutter

Write-Host "=== Android SDK Setup Helper ===" -ForegroundColor Cyan
Write-Host ""

# Check if Android SDK exists in common locations
$sdkPaths = @(
    "$env:LOCALAPPDATA\Android\Sdk",
    "$env:USERPROFILE\AppData\Local\Android\Sdk",
    "C:\Android\Sdk",
    "$env:ANDROID_HOME"
)

$foundSdk = $null
foreach ($path in $sdkPaths) {
    if ($path -and (Test-Path $path)) {
        Write-Host "Found Android SDK at: $path" -ForegroundColor Green
        $foundSdk = $path
        break
    }
}

if ($foundSdk) {
    Write-Host ""
    Write-Host "Setting up Flutter to use this SDK..." -ForegroundColor Yellow
    flutter config --android-sdk $foundSdk
    
    Write-Host ""
    Write-Host "Accepting Android licenses..." -ForegroundColor Yellow
    flutter doctor --android-licenses
    
    Write-Host ""
    Write-Host "Verifying setup..." -ForegroundColor Yellow
    flutter doctor
    
    Write-Host ""
    Write-Host "Setup complete! You can now run: flutter build apk --release" -ForegroundColor Green
} else {
    Write-Host "Android SDK not found in common locations." -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install Android Studio:" -ForegroundColor Yellow
    Write-Host "1. Download from: https://developer.android.com/studio"
    Write-Host "2. Install Android Studio"
    Write-Host "3. Open Android Studio and install Android SDK"
    Write-Host "4. Run this script again or set ANDROID_HOME manually"
    Write-Host ""
    Write-Host "Or set ANDROID_HOME environment variable manually:" -ForegroundColor Yellow
    Write-Host '[Environment]::SetEnvironmentVariable("ANDROID_HOME", "C:\Path\To\Android\Sdk", "User")'
}

Write-Host ""
Read-Host "Press Enter to exit"




