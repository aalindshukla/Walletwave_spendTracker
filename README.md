# Spend Cube - Expense Tracker App

A Flutter mobile application that automatically tracks your expenses by monitoring bank debit SMS messages. When a debit is detected, a popup appears (similar to MyGate approval requests) asking you to categorize the expense.

## Features

- 🔔 **Automatic Expense Detection**: Monitors SMS messages for bank debit notifications
- 📱 **Popup Categorization**: MyGate-style popup appears when a debit is detected
- 📊 **Category Management**: Organize expenses into predefined categories
- 📈 **Analytics Dashboard**: View category-wise spending with charts and breakdowns
- 📜 **Expense History**: Browse all your expenses with filtering options
- 💾 **Local Storage**: All data stored locally using SQLite

## Categories

- Food & Dining
- Shopping
- Transport
- Bills & Utilities
- Entertainment
- Healthcare
- Education
- Travel
- Groceries
- Personal Care
- Others

## Setup Instructions

### For Development

1. **Install Flutter dependencies:**
   ```bash
   flutter pub get
   ```

2. **Android Permissions:**
   - The app requires SMS read permission
   - Grant permission when prompted on first launch

3. **Run the app:**
   ```bash
   flutter run
   ```

### Building APK for Testing

To create an APK file for testing on your phone:

#### Prerequisites:
1. **Install Android Studio** (if not already installed):
   - Download from: https://developer.android.com/studio
   - Install Android Studio and Android SDK

2. **Set up Android SDK:**
   - Open Android Studio → Tools → SDK Manager
   - Install Android SDK (API 23+)
   - Run the setup helper: `.\setup_android_sdk.ps1`
   - Or manually set `ANDROID_HOME` environment variable

3. **Accept Android Licenses:**
   ```bash
   flutter doctor --android-licenses
   ```

#### Build APK:

**Option 1: Use the build script (Windows)**
```bash
.\build_apk.bat
```

**Option 2: Manual build**
```bash
flutter build apk --release
```

The APK will be created at:
```
build\app\outputs\flutter-apk\app-release.apk
```

**Transfer to your phone:**
1. Copy the APK file to your phone
2. Enable "Install from Unknown Sources" in phone settings
3. Open and install the APK

For detailed instructions, see `BUILD_INSTRUCTIONS.md`

## How It Works

1. The app monitors incoming SMS messages for debit patterns
2. When a debit is detected, a popup overlay appears
3. Select a category and optionally add a description
4. The expense is saved to the local database
5. View your spending history and analytics anytime

## Bank SMS Format Support

The app recognizes common debit message patterns:
- "debited Rs. 1000"
- "INR 1000 debited"
- "₹1000 debited"
- And similar variations

## Privacy

- All data is stored locally on your device
- No data is sent to external servers
- SMS messages are only read to detect debit amounts

## Requirements

- Flutter SDK 3.0.0 or higher
- Android device with SMS permission
- Android 6.0 (API level 23) or higher

