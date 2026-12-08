package com.example.device_auditor

import android.content.Context
import android.os.Handler
import android.os.Looper

/**
 * What the capture session is doing, for everyone who needs to know: the
 * service writes it, the channel to the Dart side reads and forwards it.
 *
 * It is the only place that says "capturing". The reason the last session
 * ended is also written to disk, so a session the system ended while the app
 * was closed is still explained when the app is next opened.
 */
object CaptureState {
    const val PHASE_IDLE = "idle"
    const val PHASE_STARTING = "starting"
    const val PHASE_RUNNING = "running"

    const val STOP_USER = "user"
    const val STOP_SYSTEM = "system"
    const val STOP_STORAGE_FULL = "storageFull"
    const val STOP_ERROR = "error"

    data class Snapshot(
        val phase: String = PHASE_IDLE,
        val startedAtMs: Long? = null,
        val capturedCount: Int = 0,
        val lastCaptureAtMs: Long? = null,
        val stopReason: String? = null,
        val stopAtMs: Long? = null,
        val stopDetail: String? = null,
    ) {
        fun toMap(): Map<String, Any?> = mapOf(
            "phase" to phase,
            "startedAtMs" to startedAtMs,
            "capturedCount" to capturedCount,
            "lastCaptureAtMs" to lastCaptureAtMs,
            "stopReason" to stopReason,
            "stopAtMs" to stopAtMs,
            "stopDetail" to stopDetail,
        )
    }

    private const val PREFS = "auditor_native"
    private const val PREF_RUNNING = "capture_running"
    private const val PREF_STOP_REASON = "capture_stop_reason"
    private const val PREF_STOP_AT = "capture_stop_at"
    private const val PREF_STOP_DETAIL = "capture_stop_detail"
    private const val PREF_LAST_FRAME_AT = "capture_last_frame_at"

    private val main = Handler(Looper.getMainLooper())
    private var loaded = false

    @Volatile
    var snapshot: Snapshot = Snapshot()
        private set

    /** Called on the main thread with every change of [snapshot]. */
    @Volatile
    var onChange: ((Snapshot) -> Unit)? = null

    /** Called on the main thread when a capture was stored or removed. */
    @Volatile
    var onVaultChange: (() -> Unit)? = null

    /**
     * Reads what the previous process left. A session marked as running that
     * this process knows nothing about did not end by the user's hand: the
     * system ended the process.
     */
    @Synchronized
    fun load(context: Context) {
        if (loaded) return
        loaded = true
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (prefs.getBoolean(PREF_RUNNING, false)) {
            // When the process ended is not known. The last stored frame is
            // the latest moment the session is known to have been alive;
            // "now" would hide the hole between then and this start.
            val lastAlive = prefs.getLong(PREF_LAST_FRAME_AT, 0L)
            prefs.edit()
                .putBoolean(PREF_RUNNING, false)
                .putString(PREF_STOP_REASON, STOP_SYSTEM)
                .putLong(PREF_STOP_AT, if (lastAlive > 0L) lastAlive else AppClock.nowMs())
                .putString(PREF_STOP_DETAIL, "process ended")
                .apply()
        }
        val reason = prefs.getString(PREF_STOP_REASON, null)
        if (reason != null) {
            snapshot = Snapshot(
                stopReason = reason,
                stopAtMs = prefs.getLong(PREF_STOP_AT, 0L),
                stopDetail = prefs.getString(PREF_STOP_DETAIL, null),
            )
        }
    }

    // The changes below come from the service's worker thread and from the
    // main thread. They take one lock, so a frame that finishes while the
    // session is being ended cannot bring "running" back.

    @Synchronized
    fun starting() = publish(Snapshot(phase = PHASE_STARTING))

    @Synchronized
    fun running(context: Context) {
        val now = AppClock.nowMs()
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putBoolean(PREF_RUNNING, true)
            .putLong(PREF_LAST_FRAME_AT, now)
            .remove(PREF_STOP_REASON).remove(PREF_STOP_AT).remove(PREF_STOP_DETAIL)
            .apply()
        publish(Snapshot(phase = PHASE_RUNNING, startedAtMs = now))
    }

    @Synchronized
    fun frameStored(context: Context) {
        val current = snapshot
        if (current.phase != PHASE_RUNNING) return
        val now = AppClock.nowMs()
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putLong(PREF_LAST_FRAME_AT, now)
            .apply()
        publish(current.copy(capturedCount = current.capturedCount + 1, lastCaptureAtMs = now))
        main.post { onVaultChange?.invoke() }
    }

    fun vaultChanged() {
        main.post { onVaultChange?.invoke() }
    }

    @Synchronized
    fun stopped(context: Context, reason: String, detail: String?) {
        val now = AppClock.nowMs()
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putBoolean(PREF_RUNNING, false)
            .putString(PREF_STOP_REASON, reason)
            .putLong(PREF_STOP_AT, now)
            .putString(PREF_STOP_DETAIL, detail)
            .apply()
        val current = snapshot
        publish(
            Snapshot(
                capturedCount = current.capturedCount,
                lastCaptureAtMs = current.lastCaptureAtMs,
                stopReason = reason,
                stopAtMs = now,
                stopDetail = detail,
            ),
        )
    }

    /** The user has read why the last session ended. */
    @Synchronized
    fun acknowledge(context: Context) {
        if (snapshot.phase != PHASE_IDLE) return
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .remove(PREF_STOP_REASON).remove(PREF_STOP_AT).remove(PREF_STOP_DETAIL)
            .apply()
        publish(Snapshot())
    }

    private fun publish(next: Snapshot) {
        snapshot = next
        main.post { onChange?.invoke(next) }
    }
}
