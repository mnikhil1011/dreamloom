# Flutter and plugin classes are kept by their own consumer rules.
-keep class com.android.installreferrer.** { *; }
-dontwarn com.google.android.play.core.**

# WorkManager (pulled in by the Google Mobile Ads SDK) starts with the app
# and creates its Room database by reflection (WorkDatabase_Impl). Without
# this, R8 strips the constructor and the release build crashes on start:
# "Failed to create an instance of androidx.work.impl.WorkDatabase".
-keep class * extends androidx.room.RoomDatabase { <init>(); }
