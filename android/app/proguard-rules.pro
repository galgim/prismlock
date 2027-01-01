# Google's ads library builds this database by name, which the shrinker can't
# see. The library's own rule keeps the class but not its constructor, so
# release builds crashed at launch. Flutter picks this file up by itself.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
