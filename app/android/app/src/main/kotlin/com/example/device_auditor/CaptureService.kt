package com.example.device_auditor

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.Image
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.util.DisplayMetrics
import android.view.Display
import java.io.ByteArrayOutputStream
import java.io.IOException

/**
 * The capture session: a foreground service that owns the screen projection
 * and stores one picture of the screen per interval.
 *
 * It is always visible. It runs only with a notification the user cannot
 * swipe away (with a Stop button), and the system adds its own
 * screen-sharing sign. It starts only from the Start button, after the
 * system's own consent dialog, and it never starts itself again: not after
 * the system ends it, not after a restart of the device.
 *
 * Between two pictures nothing is rendered: the projection's virtual display
 * has no surface. For a picture the surface is attached, one frame is taken,
 * and the surface is removed again. With the screen off or the device locked
 * no picture is taken at all.
 *
 * Everything below runs on one background thread, so no two steps overlap.
 */
class CaptureService : Service() {
    private lateinit var thread: HandlerThread
    private lateinit var worker: Handler
    private val main = Handler(Looper.getMainLooper())
    private val store by lazy { CaptureStore(applicationContext) }

    private var settings = CaptureSettings(30, 65, 60)
    private var projection: MediaProjection? = null
    private var display: VirtualDisplay? = null
    private var reader: ImageReader? = null
    private var screenWidth = 0
    private var screenHeight = 0
    private var width = 0
    private var height = 0
    private var grabbing = false
    private var failuresInARow = 0
    private var lastSweepAtMs = 0L

    @Volatile
    private var ended = false

    private val tick = Runnable { onTick() }
    private val grabTimeout = Runnable { onGrabFailed("no frame arrived") }

    private val projectionCallback = object : MediaProjection.Callback() {
        // The system took the projection away: the screen was locked (on
        // recent Android versions), another app started to record, or the
        // user stopped it from the system's own control.
        override fun onStop() = end(CaptureState.STOP_SYSTEM, "projection stopped")

        override fun onCapturedContentResize(width: Int, height: Int) {
            worker.post { fitToScreen() }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        thread = HandlerThread("auditor-capture").also { it.start() }
        worker = Handler(thread.looper)
        instance = this
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> begin(intent)
            ACTION_STOP -> end(CaptureState.STOP_USER, null)
            // Not sticky, so there is no restart with a null intent; if one
            // arrives anyway there is nothing this service may do with it.
            else -> if (projection == null) stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun begin(intent: Intent) {
        if (projection != null) {
            reportStart(true, null)
            return
        }
        settings = CaptureSettings(
            intent.getIntExtra(EXTRA_INTERVAL, 30),
            intent.getIntExtra(EXTRA_QUALITY, 65),
            intent.getIntExtra(EXTRA_SCALE, 60),
        )
        try {
            // The notification must be up before the projection is taken.
            startForeground(
                NOTIFICATION_ID,
                buildNotification(),
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION,
            )
            val data: Intent? = if (Build.VERSION.SDK_INT >= 33) {
                intent.getParcelableExtra(EXTRA_RESULT_DATA, Intent::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(EXTRA_RESULT_DATA)
            }
            val manager = getSystemService(MediaProjectionManager::class.java)
            val granted = manager.getMediaProjection(
                intent.getIntExtra(EXTRA_RESULT_CODE, 0),
                requireNotNull(data) { "no consent result" },
            ) ?: error("projection not granted")
            // Must be registered before the virtual display is created.
            granted.registerCallback(projectionCallback, worker)
            projection = granted
            worker.post {
                try {
                    createDisplay(granted)
                    CaptureState.running(applicationContext)
                    reportStart(true, null)
                    worker.postDelayed(tick, FIRST_FRAME_DELAY_MS)
                } catch (e: Exception) {
                    reportStart(false, e.toString())
                    end(CaptureState.STOP_ERROR, "display: $e")
                }
            }
        } catch (e: Exception) {
            reportStart(false, e.toString())
            end(CaptureState.STOP_ERROR, "start: $e")
        }
    }

    private fun createDisplay(granted: MediaProjection) {
        val metrics = screenMetrics()
        screenWidth = metrics.widthPixels
        screenHeight = metrics.heightPixels
        val (w, h) = settings.scaled(screenWidth, screenHeight)
        width = w
        height = h
        reader = ImageReader.newInstance(w, h, PixelFormat.RGBA_8888, 2)
        // One virtual display per projection, created once and without a
        // surface. It is resized, never created again.
        display = granted.createVirtualDisplay(
            "auditor-capture", w, h, metrics.densityDpi,
            DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR, null, null, worker,
        )
    }

    private fun screenMetrics(): DisplayMetrics {
        val screen = getSystemService(DisplayManager::class.java).getDisplay(Display.DEFAULT_DISPLAY)
        // The real size of the screen as it is turned now. The replacement
        // API needs a window, which a service does not have.
        @Suppress("DEPRECATION")
        return DisplayMetrics().also { screen.getRealMetrics(it) }
    }

    /** Follows a rotation of the screen or a change of the picture size. */
    private fun fitToScreen() {
        if (ended || grabbing) return
        val current = display ?: return
        val metrics = screenMetrics()
        val (w, h) = settings.scaled(metrics.widthPixels, metrics.heightPixels)
        if (w == width && h == height) return
        screenWidth = metrics.widthPixels
        screenHeight = metrics.heightPixels
        width = w
        height = h
        current.surface = null
        reader?.close()
        reader = ImageReader.newInstance(w, h, PixelFormat.RGBA_8888, 2)
        current.resize(w, h, metrics.densityDpi)
    }

    private fun onTick() {
        if (ended) return
        worker.postDelayed(tick, settings.intervalSeconds * 1000L)
        sweepIfDue()
        // A frame that is still being taken or stored is not overtaken.
        if (grabbing) return
        val power = getSystemService(PowerManager::class.java)
        val keyguard = getSystemService(KeyguardManager::class.java)
        if (!power.isInteractive || keyguard.isKeyguardLocked) return
        fitToScreen()
        val target = reader ?: return
        val current = display ?: return
        grabbing = true
        try {
            target.acquireLatestImage()?.close()
            target.setOnImageAvailableListener({ onFrame(it) }, worker)
            current.surface = target.surface
            worker.postDelayed(grabTimeout, FRAME_TIMEOUT_MS)
        } catch (e: Exception) {
            onGrabFailed("attach: $e")
        }
    }

    private fun detach() {
        worker.removeCallbacks(grabTimeout)
        try {
            reader?.setOnImageAvailableListener(null, null)
            display?.surface = null
        } catch (_: Exception) {
            // The display is already gone; the session is ending.
        }
    }

    private fun onFrame(source: ImageReader) {
        if (ended || !grabbing) return
        val image = try {
            source.acquireLatestImage()
        } catch (_: Exception) {
            null
        } ?: return
        val takenAtMs = AppClock.nowMs()
        detach()
        try {
            val bitmap = image.use(::toBitmap)
            val encoded = ByteArrayOutputStream(96 * 1024)
            val format = if (Build.VERSION.SDK_INT >= 30) {
                Bitmap.CompressFormat.WEBP_LOSSY
            } else {
                @Suppress("DEPRECATION")
                Bitmap.CompressFormat.WEBP
            }
            val compressed = bitmap.compress(format, settings.quality, encoded)
            val w = bitmap.width
            val h = bitmap.height
            bitmap.recycle()
            if (!compressed) throw IOException("picture could not be encoded")
            store.put(takenAtMs, w, h, settings, encoded.toByteArray())
            failuresInARow = 0
            grabbing = false
            CaptureState.frameStored(applicationContext)
        } catch (e: IOException) {
            grabbing = false
            if (store.directory.usableSpace < LOW_SPACE_BYTES) {
                end(CaptureState.STOP_STORAGE_FULL, e.message)
            } else {
                countFailure("store: ${e.message}")
            }
        } catch (e: Exception) {
            grabbing = false
            countFailure("frame: $e")
        }
    }

    private fun toBitmap(image: Image): Bitmap {
        val plane = image.planes[0]
        val rowPixels = plane.rowStride / plane.pixelStride
        val padded = Bitmap.createBitmap(rowPixels, image.height, Bitmap.Config.ARGB_8888)
        padded.copyPixelsFromBuffer(plane.buffer)
        if (rowPixels == image.width) return padded
        // Rows are padded on some devices; the padding is cut off.
        return Bitmap.createBitmap(padded, 0, 0, image.width, image.height).also { padded.recycle() }
    }

    private fun onGrabFailed(detail: String) {
        if (ended) return
        detach()
        grabbing = false
        countFailure(detail)
    }

    /** One failed picture is skipped; several in a row end the session. */
    private fun countFailure(detail: String) {
        failuresInARow++
        if (failuresInARow >= MAX_FAILURES_IN_A_ROW) end(CaptureState.STOP_ERROR, detail)
    }

    /**
     * Keeps a long session within the storage limits even when the app's
     * screens are closed and the Dart side is not there to do it.
     */
    private fun sweepIfDue() {
        val now = AppClock.nowMs()
        if (now - lastSweepAtMs in 0 until SWEEP_EVERY_MS) return
        lastSweepAtMs = now
        val policy = RetentionJobService.storedPolicy(applicationContext) ?: return
        try {
            if (store.sweep(policy.first, policy.second).first > 0) CaptureState.vaultChanged()
        } catch (_: Exception) {
            // The next pass tries again.
        }
    }

    private fun applySettings(next: CaptureSettings) {
        if (ended || next == settings) return
        val intervalChanged = next.intervalSeconds != settings.intervalSeconds
        settings = next
        if (intervalChanged) {
            worker.removeCallbacks(tick)
            worker.postDelayed(tick, next.intervalSeconds * 1000L)
        }
        fitToScreen()
    }

    /** Ends the session once, whoever asks and however often. */
    private fun end(reason: String, detail: String?) {
        worker.post {
            if (ended) return@post
            ended = true
            worker.removeCallbacksAndMessages(null)
            release()
            CaptureState.stopped(applicationContext, reason, detail)
            main.post {
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
        }
    }

    private fun release() {
        try {
            reader?.setOnImageAvailableListener(null, null)
            display?.release()
            reader?.close()
            projection?.unregisterCallback(projectionCallback)
            projection?.stop()
        } catch (_: Exception) {
            // Already released by the system.
        }
        display = null
        reader = null
        projection = null
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        if (!ended) {
            // Destroyed without having ended: the system did it.
            ended = true
            worker.removeCallbacksAndMessages(null)
            release()
            CaptureState.stopped(applicationContext, CaptureState.STOP_SYSTEM, "service destroyed")
        }
        thread.quitSafely()
        super.onDestroy()
    }

    private fun reportStart(started: Boolean, detail: String?) {
        main.post {
            val callback = onStartResult
            onStartResult = null
            callback?.invoke(started, detail)
        }
    }

    private fun buildNotification(): Notification {
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL_ID,
                getString(R.string.capture_channel_name),
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = getString(R.string.capture_channel_description)
                setShowBadge(false)
            },
        )
        val immutable = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java), immutable,
        )
        val stop = PendingIntent.getService(
            this, 1, Intent(this, CaptureService::class.java).setAction(ACTION_STOP), immutable,
        )
        val builder = Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_capture)
            .setContentTitle(getString(R.string.capture_notification_title))
            .setContentText(getString(R.string.capture_notification_text))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_SERVICE)
            .setContentIntent(open)
            .addAction(
                Notification.Action.Builder(
                    null, getString(R.string.capture_notification_stop), stop,
                ).build(),
            )
        if (Build.VERSION.SDK_INT >= 31) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        return builder.build()
    }

    companion object {
        const val ACTION_START = "com.example.device_auditor.capture.START"
        const val ACTION_STOP = "com.example.device_auditor.capture.STOP"
        const val EXTRA_RESULT_CODE = "resultCode"
        const val EXTRA_RESULT_DATA = "resultData"
        const val EXTRA_INTERVAL = "intervalSeconds"
        const val EXTRA_QUALITY = "quality"
        const val EXTRA_SCALE = "scalePercent"

        const val CHANNEL_ID = "capture"
        private const val NOTIFICATION_ID = 1
        private const val FIRST_FRAME_DELAY_MS = 500L
        private const val FRAME_TIMEOUT_MS = 2000L
        private const val MAX_FAILURES_IN_A_ROW = 3
        private const val LOW_SPACE_BYTES = 8L * 1024 * 1024
        private const val SWEEP_EVERY_MS = 10L * 60 * 1000

        @Volatile
        private var instance: CaptureService? = null

        /**
         * Told once, on the main thread, whether the session that was just
         * asked for is running.
         */
        @Volatile
        var onStartResult: ((started: Boolean, detail: String?) -> Unit)? = null

        val isAlive: Boolean get() = instance != null

        /** Hands changed settings to the running session, if there is one. */
        fun update(next: CaptureSettings) {
            val service = instance ?: return
            service.worker.post { service.applySettings(next) }
        }

        fun stop(context: Context) {
            if (instance == null) return
            context.startService(
                Intent(context, CaptureService::class.java).setAction(ACTION_STOP),
            )
        }
    }
}
