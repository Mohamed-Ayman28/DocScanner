# Keep ML Kit text recognition classes
-keep class com.google.mlkit.vision.text.** { *; }
-keepclassmembers class com.google.mlkit.vision.text.** { *; }

# Keep ML Kit common classes
-keep class com.google.mlkit.common.** { *; }
-keepclassmembers class com.google.mlkit.common.** { *; }

# Keep Flutter specific classes
-keep class io.flutter.** { *; }
-keep class io.flutter.plugin.** { *; }

# Keep plugin classes
-keep class com.google_mlkit_text_recognition.** { *; }
-keepclassmembers class com.google_mlkit_text_recognition.** { *; }

# Keep camera plugin
-keep class io.flutter.plugins.camera.** { *; }

# Keep image cropper plugin  
-keep class com.yalantis.ucrop.** { *; }
