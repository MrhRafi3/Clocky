# Keep Flutter & alarm plugin classes for R8 minification
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.gdelataillade.alarm.** { *; }
-dontwarn com.gdelataillade.alarm.**
-dontwarn com.google.android.play.core.**
