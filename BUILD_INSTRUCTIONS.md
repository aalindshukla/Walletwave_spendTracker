# Building APK for Spend Cube

## Prerequisites

To build an APK file, you need to have Android SDK installed. Here are the steps:

### Option 1: Install Android Studio (Recommended)

1. **Download Android Studio:**
   - Visit: https://developer.android.com/studio
   - Download and install Android Studio

2. **Install Android SDK:**
   - Open Android Studio
   - Go to `Tools` → `SDK Manager`
   - Install Android SDK (API level 23 or higher)
   - Install Android SDK Build-Tools
   - Install Android SDK Platform-Tools

3. **Set Environment Variables:**
   - Find your Android SDK location (usually `C:\Users\YourName\AppData\Local\Android\Sdk`)
   - Set `ANDROID_HOME` environment variable to this path
   - Add `%ANDROID_HOME%\platform-tools` to your PATH

4. **Accept Android Licenses:**
   ```bash
   flutter doctor --android-licenses
   ```

5. **Verify Setup:**
   ```bash
   flutter doctor
   ```

### Option 2: Use Flutter's Built-in SDK (If Available)

If you have Flutter installed, you might be able to use:
```bash
flutter config --android-sdk <path-to-sdk>
```

## Building the APK

Once Android SDK is set up, run:

```bash
flutter build apk --release
```

The APK will be created at:
```
build\app\outputs\flutter-apk\app-release.apk
```

## Alternative: Build APK Bundle (AAB)

For Google Play Store:
```bash
flutter build appbundle --release
```

## Installing on Your Phone

1. Transfer the APK file to your phone
2. Enable "Install from Unknown Sources" in your phone settings
3. Open the APK file and install

## Troubleshooting

- If you get "No Android SDK found", make sure ANDROID_HOME is set correctly
- Run `flutter doctor -v` to see detailed information about your setup
- Make sure you have accepted all Android licenses




