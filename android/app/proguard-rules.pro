# ============================================================
# NutriSense AI - ProGuard/R8 Keep Rules for Release Builds
# ============================================================

# ---- Flutter Local Notifications Plugin ----
# Prevents R8 from stripping the broadcast receivers and
# serialization classes that fire scheduled notifications.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver { *; }
-keep class com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver { *; }
-keep class com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver { *; }

# ---- Gson (used internally by flutter_local_notifications) ----
-keep class com.google.gson.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn com.google.gson.**

# ---- Keep Android AlarmManager & WorkManager classes ----
-keep class androidx.core.app.NotificationCompat** { *; }
-keep class androidx.work.** { *; }

# ---- Firebase ----
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# ---- General: Keep classes accessed via reflection ----
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# ---- Prevent stripping of native Flutter engine ----
-keep class io.flutter.** { *; }
-dontwarn io.flutter.embedding.**
