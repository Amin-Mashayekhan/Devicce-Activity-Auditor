package com.example.device_auditor

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import java.util.concurrent.TimeUnit

/**
 * Deletes expired captures while the app is closed.
 *
 * The system runs it a few times a day, also after a restart of the device.
 * It needs no key and no screen: a capture is deleted by its name alone. The
 * limits it applies are the ones the user last chose; the Dart side hands
 * them over whenever they change.
 */
class RetentionJobService : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        val policy = storedPolicy(applicationContext) ?: return false
        Thread {
            try {
                CaptureStore(applicationContext).sweep(policy.first, policy.second)
            } catch (_: Exception) {
                // The next run tries again.
            }
            jobFinished(params, false)
        }.start()
        return true
    }

    // The pass is short and safe to cut off: it only deletes whole files.
    override fun onStopJob(params: JobParameters): Boolean = false

    companion object {
        private const val JOB_ID = 4101
        private const val PREFS = "auditor_native"
        private const val PREF_MAX_AGE = "retention_max_age_ms"
        private const val PREF_MAX_BYTES = "retention_max_bytes"

        /** The stored limits as (maximum age, maximum total size or null). */
        fun storedPolicy(context: Context): Pair<Long, Long?>? {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val maxAge = prefs.getLong(PREF_MAX_AGE, -1L)
            if (maxAge <= 0L) return null
            val maxBytes = prefs.getLong(PREF_MAX_BYTES, -1L)
            return maxAge to (if (maxBytes > 0L) maxBytes else null)
        }

        /** Stores the limits and makes sure the periodic pass is scheduled. */
        fun configure(context: Context, maxAgeMs: Long, maxTotalBytes: Long?) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putLong(PREF_MAX_AGE, maxAgeMs)
                .putLong(PREF_MAX_BYTES, maxTotalBytes ?: -1L)
                .apply()
            val scheduler = context.getSystemService(JobScheduler::class.java)
            if (scheduler.getPendingJob(JOB_ID) != null) return
            scheduler.schedule(
                JobInfo.Builder(JOB_ID, ComponentName(context, RetentionJobService::class.java))
                    .setPeriodic(TimeUnit.HOURS.toMillis(6))
                    .setPersisted(true)
                    .build(),
            )
        }
    }
}
