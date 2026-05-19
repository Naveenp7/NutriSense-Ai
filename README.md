# NutriSense AI

A intelligent nutrition tracking and meal planning Flutter application powered by AI. NutriSense AI helps users manage their dietary habits, receive personalized nutrition reminders, and track metabolic health through an intuitive mobile interface.

## 📋 Features

- **AI-Powered Meal Recognition**: Capture images of meals for automatic nutritional analysis
- **Personalized Reminders**: Schedule custom nutrition and hydration reminders
- **Real-time Notifications**: High-priority metabolic health alerts
- **User Authentication**: Secure Google Sign-in and email-based authentication via Firebase
- **Cloud Synchronization**: Seamless data sync across devices using Firebase Firestore
- **PDF Generation**: Export nutrition reports and meal histories
- **Offline Support**: Local data storage with Firebase sync
- **Responsive UI**: Beautiful, intuitive interface optimized for mobile

## 🛠️ Tech Stack

- **Framework**: Flutter 3.x
- **Language**: Dart
- **Backend**: Firebase (Authentication, Firestore, Cloud Storage)
- **State Management**: Provider / Bloc
- **Local Notifications**: flutter_local_notifications
- **UI Components**: Material Design 3
- **Image Processing**: image_picker, Firebase Storage
- **PDF Generation**: printing

## 📱 Supported Platforms

- **Android**: 8.0+ (API Level 26+)
- **iOS**: 11.0+
- **Web**: Experimental support
- **macOS**: Experimental support

## 🚀 Prerequisites

Before you begin, ensure you have installed:

- **Flutter**: 3.x or later ([Install Flutter](https://flutter.dev/docs/get-started/install))
- **Dart**: Included with Flutter SDK
- **Android Studio** (for Android development)
- **Xcode** (for iOS development, macOS only)
- **Git**: For version control

### Development Dependencies

```bash
flutter doctor  # Verify your Flutter installation
```

## � Quick Download

**Want to try NutriSense AI right away?**

Download the latest debug APK directly:
No ai features will work only for demo

👉 **[Download NutriSense AI APK](https://drive.google.com/file/d/1zRM1frxSTeu1-tG2br3bQsLVPvB1TC3M/view?usp=sharing)**

> Requires Android 8.0 (API 26) or higher. Simply download and install to your Android device.

## �📦 Installation

1. **Clone the repository**

```bash
git clone https://github.com/yourusername/nutrisense-ai.git
cd nutrisense_ai
```

2. **Install Flutter dependencies**

```bash
flutter clean
flutter pub get
```

3. **Configure Firebase**

   a. Create a Firebase project at [Firebase Console](https://console.firebase.google.com/)
   
   b. Add Android app:
      - Download `google-services.json` and place in `android/app/`
   
   c. Add iOS app:
      - Download `GoogleService-Info.plist` and add to `ios/Runner/`

4. **Generate required files**

```bash
dart run build_runner build --delete-conflicting-outputs
```

## 🔧 Configuration

### Firebase Setup

1. Enable Authentication methods:
   - Email/Password
   - Google Sign-in

2. Create Firestore Database:
   - Start in test mode (or configure security rules)
   - Create collections: `users`, `meals`, `reminders`

3. Configure Cloud Storage:
   - Create a storage bucket for meal images

### Android Configuration

Update `android/app/build.gradle.kts`:

```kotlin
android {
    compileSdk = 35
    
    defaultConfig {
        targetSdk = 35
        minSdk = 26
    }
}
```

### iOS Configuration

Update `ios/Podfile`:

```ruby
post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
  end
end
```

## 🏃 Running the App

### Debug Mode

```bash
# Run on connected device or emulator
flutter run

# Run with specific device
flutter run -d <device_id>

# Hot reload during development
r  # Hot reload
R  # Hot restart
q  # Quit
```

### Release Build

**Android:**

```bash
flutter build apk --release
flutter build appbundle --release
```

**iOS:**

```bash
flutter build ios --release
```

## 📂 Project Structure

```
lib/
├── main.dart                    # Application entry point
├── core/                        # Core utilities & constants
│   ├── services/               # Firebase, notifications
│   ├── constants/              # App-wide constants
│   └── utils/                  # Helper functions
├── features/                   # Feature-specific modules
│   ├── auth/                   # Authentication
│   ├── meals/                  # Meal tracking
│   ├── reminders/              # Reminder management
│   └── dashboard/              # Home screen
├── models/                     # Data models
├── services/                   # Business logic services
│   ├── notification_service.dart
│   ├── firebase_service.dart
│   └── meal_recognition_service.dart
└── widgets/                    # Reusable UI components

android/                        # Android-specific files
ios/                           # iOS-specific files
web/                           # Web-specific files
test/                          # Unit & widget tests
```

## 🧪 Testing

```bash
# Run all tests
flutter test

# Run tests with coverage
flutter test --coverage

# Run specific test file
flutter test test/widget_test.dart
```

## 🔐 Security & Best Practices

- ✅ Firebase Security Rules configured
- ✅ Sensitive data stored securely
- ✅ API keys managed via Firebase
- ✅ User data encrypted in transit
- ✅ Proper permission handling (Android 13+)

## 🐛 Troubleshooting

### Build Errors

```bash
# Clear build cache
flutter clean

# Regenerate dependencies
flutter pub get

# Update Gradle wrapper
cd android && ./gradlew wrapper --gradle-version 8.0
```

### Firebase Connection Issues

- Verify `google-services.json` is in correct location
- Check Firebase project ID matches app package name
- Ensure authentication methods are enabled

### Notification Permission Issues

- Grant POST_NOTIFICATIONS permission in app settings
- Check Android 13+ notification channel configuration

## 📝 Contributing

1. Fork the repository
2. Create feature branch: `git checkout -b feature/amazing-feature`
3. Commit changes: `git commit -m 'Add amazing feature'`
4. Push to branch: `git push origin feature/amazing-feature`
5. Open Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 👥 Author

**Your Name**
- GitHub: [@yourusername](https://github.com/yourusername)
- Email: your.email@example.com

## 🤝 Support

For support, email support@nutrisenseai.com or open an issue on GitHub.

## 🔗 Useful Links

- [Flutter Documentation](https://flutter.dev/docs)
- [Firebase Documentation](https://firebase.google.com/docs)
- [Dart Language](https://dart.dev)
- [Material Design](https://m3.material.io)

---

**Last Updated**: May 2026
**Flutter Version**: 3.x+
**Dart Version**: 3.x+
