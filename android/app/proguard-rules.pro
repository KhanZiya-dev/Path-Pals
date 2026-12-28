# Keep Flutter wrapper and Path Pals classes safe during R8 shrinking
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class com.pathpals.** { *; }

# Flutter deferred components optional Play Core references
-dontwarn com.google.android.play.core.**
