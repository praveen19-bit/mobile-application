# Flutter / Dart
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep sqflite native bindings
-keep class com.tekartik.sqflite.** { *; }

# Keep file_picker & AndroidX document APIs
-keep class com.mr.flutter.plugin.filepicker.** { *; }

# Keep Razorpay SDK (when razorpay_flutter is enabled)
-keepattributes *Annotation*
-dontwarn com.razorpay.**
-keep class com.razorpay.** { *; }
-keepclasseswithmembers class * {
    public void onPayment*(...);
}

# Remove verbose debug logs from release builds
-assumenosideeffects class android.util.Log {
    public static int d(...);
    public static int v(...);
}
