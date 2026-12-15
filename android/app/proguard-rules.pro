# Flutter Gradle Plugin provides standard Flutter embedding keep rules.
# Suppress optional Play Core deferred-component warnings when deferred components are not used.
-dontwarn com.google.android.play.core.**

-keep class com.tundralabs.fluttertts.** { *; }
-keep class xyz.luan.audioplayers.** { *; }

-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
