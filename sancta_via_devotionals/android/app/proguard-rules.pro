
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