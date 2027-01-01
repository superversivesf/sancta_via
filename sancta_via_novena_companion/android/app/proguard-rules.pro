# Sancta Via Novena - ProGuard Rules

# Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.plugins.** { *; }

# Preserve the line number information for debugging stack traces
-keepattributes SourceFile,LineNumberTable

# If you keep the line number information, uncomment this to hide the original source file name
#-renamesourcefileattribute SourceFile

# Keep native methods
-keepclassmembers class * {
    native <methods>;
}

# Keep custom serialization/deserialization classes if any
-keep class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}


# Local notifications (for novena reminders)
-keep class com.dexterous.** { *; }

# App-specific rules
-keep class net.superversive.novena_companion.** { *; }

# Flutter's embedding references Play Core's deferred-components API, which this
# app does not depend on. The io.flutter.** keeps above keep the referencing
# classes alive, so R8 reports them as fatal missing classes.
-dontwarn com.google.android.play.core.**

# flutter_local_notifications serialises notification details through Gson
# for the boot receiver; renaming/obfuscating those classes breaks alarm
# rescheduling after a device reboot (R8 is on by default in Flutter release builds).
-keep class com.dexterous.flutterlocalnotifications.** { *; }


## flutter_local_notifications — official Gson/R8 rules (reminder crash fix):
## Gson needs generic type info R8 strips; without these the notification
## receiver crashes with RuntimeException: Missing type parameter.
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken