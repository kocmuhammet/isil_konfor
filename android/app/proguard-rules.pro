# flutter_local_notifications: zamanlanmış bildirimler Gson ile saklanır;
# R8 tür bilgisini silerse release APK'da çöker.
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken

# Health Connect (health eklentisi)
-keep class androidx.health.** { *; }
-dontwarn androidx.health.**
