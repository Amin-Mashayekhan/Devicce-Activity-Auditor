package com.example.device_auditor

/**
 * Which of the system's usage events the app reads, and what it calls them.
 * The names are the Dart side's (`UsageEventType`).
 *
 * The numbers are those of `android.app.usage.UsageEvents.Event`; they are
 * repeated here so that this rule can be tested without a device.
 */
object UsageRules {
    const val ACTIVITY_RESUMED = 1
    const val ACTIVITY_PAUSED = 2
    const val SCREEN_INTERACTIVE = 15
    const val SCREEN_NON_INTERACTIVE = 16
    const val ACTIVITY_STOPPED = 23
    const val DEVICE_SHUTDOWN = 26
    const val DEVICE_STARTUP = 27

    /**
     * The name of an event the app uses, or null for one it ignores.
     *
     * "Stopped" is ignored on purpose. Moving from one screen of an app to
     * another logs: first screen paused, second screen resumed, and half a
     * second later first screen stopped, all under the same package. Read as
     * "left the front", that late event would end the session of an app that
     * is still in front. "Paused" alone marks leaving the front.
     */
    fun nameOf(eventType: Int): String? = when (eventType) {
        ACTIVITY_RESUMED -> "foreground"
        ACTIVITY_PAUSED -> "background"
        SCREEN_NON_INTERACTIVE -> "screenOff"
        SCREEN_INTERACTIVE -> "screenOn"
        DEVICE_SHUTDOWN -> "shutdown"
        DEVICE_STARTUP -> "startup"
        else -> null
    }

    /** Whether an event of this name belongs to an app. */
    fun hasApp(name: String): Boolean = name == "foreground" || name == "background"
}
