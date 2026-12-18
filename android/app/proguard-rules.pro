# Release builds are shrunk by R8. flutter_local_notifications stores scheduled
# reminders with GSON, which needs generic type information that R8 strips:
# without these rules every reminder fails with "Missing type parameter" in
# release builds only (debug builds are not shrunk). Rules from the plugin's
# README and google/gson examples/android-proguard-example/proguard.cfg.

# The plugin's own classes (serialized with GSON).
-keep class com.dexterous.** { *; }

# GSON: keep generic signatures and annotations.
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses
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
