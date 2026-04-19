# Flutter Local Notifications - Keep all classes and methods
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn com.dexterous.flutterlocalnotifications.**

# Keep AndroidX notification classes
-keep class androidx.core.app.NotificationCompat** { *; }
-keep class androidx.core.app.NotificationManagerCompat** { *; }
-dontwarn androidx.core.app.**

# Keep WorkManager classes for scheduled notifications
-keep class androidx.work.** { *; }
-dontwarn androidx.work.**

# Keep all notification-related classes
-keep class * extends android.app.Notification { *; }
-keep class * extends android.app.NotificationManager { *; }
-keep class android.app.AlarmManager { *; }

# Keep Hive classes and generated adapters
-keep class hive.** { *; }
-keep class * extends hive.** { *; }
-keepclassmembers class * extends hive.** { *; }

# Keep all model classes with Hive annotations
-keep @interface hive.HiveType
-keep @interface hive.HiveField
-keep @hive.HiveType class * { *; }
-keepclassmembers class * {
    @hive.HiveField *;
}

# Keep generic signatures for notification plugin
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses

# Keep timezone data
-keep class org.threeten.** { *; }
-dontwarn org.threeten.**

