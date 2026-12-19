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

# İleride küçültme yeniden açılırsa: JNI ile Dart'tan çağrılan sınıflar
-keep class io.flutter.plugins.sharedpreferences.** { *; }
-keep class com.github.dart_lang.jni.** { *; }
-keep class kotlin.coroutines.Continuation { *; }
