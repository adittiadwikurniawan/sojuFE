# ProGuard / R8 rules untuk rilis produksi SOJU FnB (Android)

# flutter_local_notifications (menjaga Gson / model notifikasi lokal agar tidak di-strip R8)
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keepclassmembers class com.dexterous.flutterlocalnotifications.** { *; }

# flutter_secure_storage + Google Tink crypto
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**

# AndroidX Core & NotificationCompat
-keep class androidx.core.app.NotificationCompat** { *; }
-keep class androidx.core.graphics.drawable.IconCompat { *; }
