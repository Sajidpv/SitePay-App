# Flutter's Gradle plugin already adds the keep rules the engine needs.
# Remove log calls from release builds.
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
