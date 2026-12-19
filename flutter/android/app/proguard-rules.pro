# ML Kit optional script modules (not bundled)
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Keep ML Kit and Firebase ComponentRegistrar DI classes used by MlKitInitProvider
-keep class com.google.mlkit.** { *; }
-keepclassmembers class com.google.mlkit.** { *; }
-keep class com.google.firebase.components.** { *; }
-keepclassmembers class * implements com.google.firebase.components.ComponentRegistrar { *; }
-keep class * extends com.google.mlkit.common.sdkinternal.LazyInstanceMap { *; }

# Keep Google Play Services & Sign-In classes
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# Keep Isar native bindings
-keep class dev.isar.** { *; }
-keep class io.isar.** { *; }
