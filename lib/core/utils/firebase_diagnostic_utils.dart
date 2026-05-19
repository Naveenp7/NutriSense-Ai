import 'package:flutter/services.dart';

class FirebaseDiagnosticUtils {
  /// Translates a Firebase/Google Sign-In error into a developer-actionable guide.
  static String getFriendlyErrorMessage(Object e) {
    if (e is PlatformException) {
      switch (e.code) {
        case '10':
          return "DEVELOPER_ERROR: This usually means your local SHA-1 fingerprint is missing from the Firebase Console. See the implementation plan in your workspace for fix steps.";
        case '12500':
          return "SIGN_IN_FAILED: Mismatched package name or SHA-1. Ensure your local debug.keystore matches what's in Firebase.";
        case '12501':
          return "Sign-in was cancelled by the user.";
        case 'network_error':
          return "Please check your internet connection.";
      }
      
      if (e.message?.contains("SecurityException") ?? false) {
        return "SECURITY_EXCEPTION: mGMS (Google Play Services) rejected the app's package name. Ensure your 'applicationId' is correct in build.gradle.kts.";
      }
    }
    
    return "An unexpected authentication error occurred: ${e.toString()}";
  }

  /// Detailed log for ADB/Debug Console
  static void logTechnicalError(Object e) {
    print("---------- FIREBASE DIAGNOSTIC LOG ----------");
    print("Type: ${e.runtimeType}");
    if (e is PlatformException) {
      print("Code: ${e.code}");
      print("Message: ${e.message}");
      print("Details: ${e.details}");
    } else {
      print("Error: $e");
    }
    print("---------------------------------------------");
  }
}
