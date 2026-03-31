@echo off
echo Building Spend Cube APK...
echo.

REM Check if Flutter is available
where flutter >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Flutter is not in your PATH
    echo Please add Flutter to your PATH or run this from Flutter's bin directory
    pause
    exit /b 1
)

REM Get dependencies
echo Getting Flutter dependencies...
call flutter pub get
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Failed to get dependencies
    pause
    exit /b 1
)

REM Build APK
echo.
echo Building release APK...
call flutter build apk --release
if %ERRORLEVEL% NEQ 0 (
    echo.
    echo ERROR: Failed to build APK
    echo.
    echo Make sure you have:
    echo 1. Android SDK installed
    echo 2. ANDROID_HOME environment variable set
    echo 3. Accepted Android licenses (run: flutter doctor --android-licenses)
    echo.
    echo See BUILD_INSTRUCTIONS.md for detailed setup instructions
    pause
    exit /b 1
)

echo.
echo ========================================
echo APK built successfully!
echo.
echo Location: build\app\outputs\flutter-apk\app-release.apk
echo.
echo You can now transfer this file to your phone and install it.
echo ========================================
pause




