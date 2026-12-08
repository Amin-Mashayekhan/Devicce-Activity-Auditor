package com.example.device_auditor

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Process
import android.provider.Settings

/**
 * Reads which app was in front when, from the system's own usage record.
 *
 * It reads times and package names only, never anything from inside an app.
 * The user grants the access in the system's settings and can take it back
 * there at any time.
 */
class UsageReader(private val context: Context) {
    fun hasAccess(): Boolean {
        val ops = context.getSystemService(AppOpsManager::class.java)
        return ops.unsafeCheckOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName,
        ) == AppOpsManager.MODE_ALLOWED
    }

    fun openAccessSettings() {
        context.startActivity(
            Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    /**
     * The events between [startMs] and [endMs], oldest first, as
     * `[type, timeMs, packageName?]`, with the display names of the apps
     * that appear. The type names are the Dart side's.
     */
    fun query(startMs: Long, endMs: Long): Map<String, Any> {
        val manager = context.getSystemService(UsageStatsManager::class.java)
        val result = ArrayList<List<Any?>>()
        val packages = LinkedHashSet<String>()
        // Null while the device has not been unlocked since it started.
        val events: UsageEvents? = manager.queryEvents(startMs, endMs)
        val event = UsageEvents.Event()
        while (events != null && events.getNextEvent(event)) {
            // Which events count, and as what, is decided in UsageRules.
            val name = UsageRules.nameOf(event.eventType) ?: continue
            if (UsageRules.hasApp(name)) {
                if (name == "foreground") packages.add(event.packageName)
                result.add(listOf(name, event.timeStamp, event.packageName))
            } else {
                result.add(listOf(name, event.timeStamp, null))
            }
        }
        val labels = HashMap<String, String>()
        val pm = context.packageManager
        for (name in packages) {
            try {
                labels[name] = pm.getApplicationLabel(pm.getApplicationInfo(name, 0)).toString()
            } catch (_: PackageManager.NameNotFoundException) {
                // Removed since, or not visible to this app: the id is shown.
            }
        }
        return mapOf("events" to result, "labels" to labels)
    }
}
