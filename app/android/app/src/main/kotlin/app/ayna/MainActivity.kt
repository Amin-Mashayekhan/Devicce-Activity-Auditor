package app.ayna

import android.Manifest
import android.app.Activity
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.media.projection.MediaProjectionConfig
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * The app's one screen host, and the bridge between the Dart side and the
 * native services.
 *
 * The bridge is thin on purpose: it turns a call into a call of one of the
 * classes beside it and sends the answer back. Rules live in those classes.
 * Anything slow runs on a background thread; answers go back on the main
 * thread.
 */
class MainActivity : FlutterActivity() {
    private val main = Handler(Looper.getMainLooper())
    private val background: ExecutorService = Executors.newSingleThreadExecutor()
    private val store by lazy { CaptureStore(applicationContext) }
    private val usage by lazy { UsageReader(applicationContext) }
    private val fingerprint by lazy { FingerprintCheck(this) }

    private var events: EventChannel.EventSink? = null
    private var pendingStart: PendingStart? = null

    // Kept as fields so that this activity only ever removes its own
    // listeners: an older instance that is destroyed late must not cut off
    // the one that replaced it.
    private val statusListener: (CaptureState.Snapshot) -> Unit = { snapshot ->
        events?.success(snapshot.toMap() + ("type" to "status"))
    }
    private val vaultListener: () -> Unit = { events?.success(mapOf("type" to "vault")) }
    private val startListener: (Boolean, String?) -> Unit = { started, _ ->
        finishStart(if (started) "started" else "failed")
    }

    private class PendingStart(val settings: CaptureSettings, val result: MethodChannel.Result)

    override fun onCreate(savedInstanceState: Bundle?) {
        // In a build made for users, the app's screens are kept out of
        // screenshots, screen recordings and the recent-apps picture. A debug
        // build leaves them open so the app can be tested and demonstrated.
        if (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE == 0) {
            window.setFlags(
                WindowManager.LayoutParams.FLAG_SECURE,
                WindowManager.LayoutParams.FLAG_SECURE,
            )
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        CaptureState.load(applicationContext)
        background.execute { store.removeLeftovers() }
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "device_auditor/native").setMethodCallHandler(::onCall)
        EventChannel(messenger, "device_auditor/events").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                    events = sink
                    CaptureState.onChange = statusListener
                    CaptureState.onVaultChange = vaultListener
                }

                override fun onCancel(arguments: Any?) {
                    events = null
                    removeListeners()
                }
            },
        )
    }

    private fun removeListeners() {
        if (CaptureState.onChange === statusListener) CaptureState.onChange = null
        if (CaptureState.onVaultChange === vaultListener) CaptureState.onVaultChange = null
    }

    override fun onDestroy() {
        events = null
        removeListeners()
        // A consent dialog that was open has no one left to answer to.
        pendingStart = null
        if (CaptureService.onStartResult === startListener) CaptureService.onStartResult = null
        fingerprint.close()
        background.shutdown()
        super.onDestroy()
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "captureStatus" -> result.success(CaptureState.snapshot.toMap())
            "captureStart" -> startCapture(settingsOf(call), result)
            "captureUpdate" -> {
                CaptureService.update(settingsOf(call))
                result.success(null)
            }
            "captureStop" -> {
                CaptureService.stop(applicationContext)
                result.success(null)
            }
            "captureAcknowledge" -> {
                CaptureState.acknowledge(applicationContext)
                result.success(null)
            }
            "vaultOpen" -> {
                val sealed = call.arguments as? ByteArray ?: ByteArray(0)
                inBackground(result) { store.open(sealed) }
            }
            "retentionConfigure" -> {
                RetentionJobService.configure(
                    applicationContext,
                    call.argument<Number>("maxAgeMs")!!.toLong(),
                    call.argument<Number>("maxTotalBytes")?.toLong(),
                )
                result.success(null)
            }
            "retentionSweep" -> {
                val maxAge = call.argument<Number>("maxAgeMs")!!.toLong()
                val maxBytes = call.argument<Number>("maxTotalBytes")?.toLong()
                inBackground(result) {
                    val (deleted, freed) = store.sweep(maxAge, maxBytes)
                    if (deleted > 0) CaptureState.vaultChanged()
                    mapOf("deleted" to deleted, "freedBytes" to freed)
                }
            }
            "usageAccess" -> result.success(if (usage.hasAccess()) "granted" else "denied")
            "usageOpenSettings" -> {
                usage.openAccessSettings()
                result.success(null)
            }
            "usageQuery" -> {
                val start = call.argument<Number>("startMs")!!.toLong()
                val end = call.argument<Number>("endMs")!!.toLong()
                inBackground(result) { usage.query(start, end) }
            }
            "biometricAvailable" -> result.success(fingerprint.isAvailable())
            "biometricAsk" -> fingerprint.ask(call.argument<String>("title") ?: "") {
                result.success(it)
            }
            else -> result.notImplemented()
        }
    }

    private fun settingsOf(call: MethodCall) = CaptureSettings(
        call.argument<Int>("intervalSeconds")!!,
        call.argument<Int>("quality")!!,
        call.argument<Int>("scalePercent")!!,
    )

    /** Runs [work] off the main thread and answers on the main thread. */
    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        background.execute {
            try {
                val value = work()
                main.post { result.success(value) }
            } catch (e: CaptureStore.DamagedCaptureException) {
                main.post { result.error("damaged", e.message, null) }
            } catch (e: Exception) {
                main.post { result.error("failed", e.toString(), null) }
            }
        }
    }

    /**
     * Start, as the user sees it: allow the notification, then answer the
     * system's own "share your screen?" dialog. Saying no to either means
     * nothing is captured. The notification is not optional: it is what
     * keeps the session visible.
     */
    private fun startCapture(settings: CaptureSettings, result: MethodChannel.Result) {
        if (CaptureState.snapshot.phase != CaptureState.PHASE_IDLE || pendingStart != null) {
            result.success(if (CaptureService.isAlive) "started" else "failed")
            return
        }
        pendingStart = PendingStart(settings, result)
        val needsPermission = Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        if (needsPermission) {
            requestPermissions(
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                REQUEST_NOTIFICATIONS,
            )
        } else {
            askForProjection()
        }
    }

    /**
     * Whether the session's notification would really be seen. The permission
     * is not the whole answer: before Android 13 there is none to ask for,
     * and on every version the user can switch off the app's notifications
     * or this one kind of them in the system's settings.
     */
    private fun notificationWouldShow(): Boolean {
        val manager = getSystemService(NotificationManager::class.java)
        if (!manager.areNotificationsEnabled()) return false
        val channel = manager.getNotificationChannel(CaptureService.CHANNEL_ID)
        return channel == null || channel.importance != NotificationManager.IMPORTANCE_NONE
    }

    private fun askForProjection() {
        if (!notificationWouldShow()) {
            finishStart("consentDenied")
            return
        }
        try {
            val manager = getSystemService(MediaProjectionManager::class.java)
            // Ayna records the whole screen. From Android 14 the system would
            // also offer "a single app"; choosing it brings that app to the
            // front before Ayna gets the answer, and Android then refuses to
            // start the capture service from the background. So only the
            // whole screen is offered; the person still has to agree.
            val ask = if (Build.VERSION.SDK_INT >= 34) {
                manager.createScreenCaptureIntent(
                    MediaProjectionConfig.createConfigForDefaultDisplay(),
                )
            } else {
                manager.createScreenCaptureIntent()
            }
            startActivityForResult(ask, REQUEST_PROJECTION)
        } catch (e: Exception) {
            finishStart("failed")
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_NOTIFICATIONS) return
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            askForProjection()
        } else {
            finishStart("consentDenied")
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_PROJECTION) return
        if (resultCode == Activity.RESULT_OK && data != null) {
            startService(resultCode, data)
        } else {
            finishStart("consentDenied")
        }
    }

    private fun startService(resultCode: Int, data: Intent) {
        val pending = pendingStart ?: return
        CaptureState.starting()
        CaptureService.onStartResult = startListener
        try {
            startForegroundService(
                Intent(this, CaptureService::class.java)
                    .setAction(CaptureService.ACTION_START)
                    .putExtra(CaptureService.EXTRA_RESULT_CODE, resultCode)
                    .putExtra(CaptureService.EXTRA_RESULT_DATA, data)
                    .putExtra(CaptureService.EXTRA_INTERVAL, pending.settings.intervalSeconds)
                    .putExtra(CaptureService.EXTRA_QUALITY, pending.settings.quality)
                    .putExtra(CaptureService.EXTRA_SCALE, pending.settings.scalePercent),
            )
        } catch (e: Exception) {
            CaptureService.onStartResult = null
            CaptureState.stopped(applicationContext, CaptureState.STOP_ERROR, "start: $e")
            finishStart("failed")
        }
    }

    private fun finishStart(outcome: String) {
        val pending = pendingStart ?: return
        pendingStart = null
        pending.result.success(outcome)
    }

    private companion object {
        const val REQUEST_NOTIFICATIONS = 4101
        const val REQUEST_PROJECTION = 4102
    }
}
