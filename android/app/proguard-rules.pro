# Flutter
-dontwarn io.flutter.**
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# ZEGO Express Engine — the Flutter plugin looks up handler methods by
# *string name* via reflection. R8 renaming those methods makes every
# DartCall (createEngine, loginRoom, publish, …) throw NoSuchMethodException
# and the call UI stays stuck on "Calling…".
-keep class im.zego.** { *; }
-keep class com.zego.** { *; }
-keepclassmembers class im.zego.** { *; }
-keepclassmembers class com.zego.** { *; }
-dontwarn im.zego.**
-dontwarn com.zego.**

# CallKit / ringtone plugins used during calls
-keep class com.hiennv.flutter_callkit_incoming.** { *; }
-keep class com.flutter_ringtone_player.** { *; }

# Razorpay Standard Checkout
-keepattributes *Annotation*
-dontwarn com.razorpay.**
-keep class com.razorpay.** { *; }
-keepclasseswithmembers class * {
  public void onPayment*(...);
}

# Google ML Kit text recognition — optional script packs not bundled.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
