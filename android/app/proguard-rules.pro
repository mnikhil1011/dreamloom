# Flutter and plugin classes are kept by their own consumer rules.
-keep class com.android.installreferrer.** { *; }
-dontwarn com.google.android.play.core.**

# Test build 1 crashed at launch on every phone: the ads SDK starts
# WorkManager, which opens a Room database whose generated class
# (WorkDatabase_Impl) is created by name. R8 removed it from release builds,
# so the app died before the first frame. Keep every Room database class and
# its constructor, and WorkManager's internals. tool/apk_smoke.sh checks
# this on emulators before any APK is published.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.** { *; }
-keep class androidx.startup.** { *; }
-keepnames class * extends androidx.startup.Initializer
