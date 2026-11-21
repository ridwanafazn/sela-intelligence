# SQLCipher native classes are loaded reflectively by sqflite_sqlcipher.
-keep class net.sqlcipher.** { *; }
-keep class net.sqlcipher.database.** { *; }
