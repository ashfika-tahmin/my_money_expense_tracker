# R8/ProGuard rules for release builds (used by minifyEnabled + shrinkResources).

# --- Flutter engine / embedding ---------------------------------------------
# The Flutter engine is a prebuilt .so, but its Java/Kotlin embedding is
# referenced from native code and via reflection.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# --- General reflection / metadata ------------------------------------------
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod,SourceFile,LineNumberTable
-keepclasseswithmembernames class * { native <methods>; }

# --- Google Play services / Firebase ----------------------------------------
# Most Firebase/Play Services artifacts ship consumer rules; these cover the
# remaining dynamic lookups and suppress missing optional-module warnings.
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**
-dontwarn com.google.common.**

# --- Plugins that reflect over model classes ---------------------------------
# flutter_local_notifications / shared_preferences style plugins resolve
# classes by name from generated registrants.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class io.flutter.plugins.sharedpreferences.** { *; }
