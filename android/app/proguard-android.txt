# Add your specific ProGuard rules here for OyaSave
# Keep Flutter classes and methods
-keep class io.flutter.app.** { *; }
-keep class io.flutter.embedding.android.** { *; }

# Keep WhatsApp related classes
-keep class com.whatsapp.** { *; }
-keep class com.whatsapp.w4b.** { *; }

# Keep provider classes
-keep class * extends androidx.core.content.FileProvider
-keep class * extends android.content.ContentProvider

# Keep model classes
-keep class * implements android.os.Parcelable
-keep class * extends java.io.Serializable

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Remove unused code
-assumenosideeffects class **
-dontwarn ** 
-dontnote ** 

# Optimize for size
-optimizations !code/simplification/arithmetic
-optimizations !code/simplification/cast
-optimizations !code/simplification/conditional

# Keep essential Android components
-keep class android.**
-keep class androidx.**
-keep class * extends android.app.Activity
-keep class * extends android.app.Application
-keep class * extends android.app.Service

# Remove logging in release
-assumenosideeffects class android.util.Log
-dontwarn android.util.Log

# Keep custom application class
-keep class com.oyasave.oyasave.MainActivity

# Keep R8/ProGuard optimizations
-keepattributes *Annotation*
-keepclassmembers class * {
    @androidx.annotation.Keep <methods>;
}

# Keep Flutter engine
-keep class io.flutter.embedding.engine.** { *; }
