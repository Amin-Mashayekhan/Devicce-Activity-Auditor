package com.example.device_auditor

import android.app.Activity
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal

/**
 * The system's fingerprint prompt, used to open the app's lock.
 *
 * It uses the prompt that is part of Android itself, so the app needs no
 * library for it. Only a strong biometric counts (a fingerprint, or a face
 * check of the same class); the device's own PIN is not offered, because the
 * app has its own.
 *
 * Android 10 cannot be told to accept only a strong biometric, so there the
 * check is not offered at all and the PIN is the way in.
 */
class FingerprintCheck(private val activity: Activity) {
    private var cancel: CancellationSignal? = null

    /** True when a strong biometric is enrolled and can be asked for now. */
    fun isAvailable(): Boolean {
        if (Build.VERSION.SDK_INT < 30) return false
        val manager = activity.getSystemService(BiometricManager::class.java) ?: return false
        return manager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG) ==
            BiometricManager.BIOMETRIC_SUCCESS
    }

    /**
     * Shows the prompt and reports once: [SUCCESS], [FAILED] (cancelled, or
     * too many wrong tries) or [UNAVAILABLE].
     */
    fun ask(title: String, onDone: (String) -> Unit) {
        if (cancel != null) {
            onDone(FAILED)
            return
        }
        if (!isAvailable()) {
            onDone(UNAVAILABLE)
            return
        }
        val signal = CancellationSignal()
        cancel = signal
        var answered = false
        fun finish(outcome: String) {
            if (answered) return
            answered = true
            if (cancel === signal) cancel = null
            onDone(outcome)
        }
        try {
            val builder = BiometricPrompt.Builder(activity)
                .setTitle(title)
                .setNegativeButton(
                    activity.getString(android.R.string.cancel),
                    activity.mainExecutor,
                ) { _, _ -> finish(FAILED) }
            if (Build.VERSION.SDK_INT >= 30) {
                builder.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
            }
            builder.build().authenticate(
                signal,
                activity.mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(
                        result: BiometricPrompt.AuthenticationResult,
                    ) = finish(SUCCESS)

                    override fun onAuthenticationError(code: Int, message: CharSequence) {
                        val gone = code == BiometricPrompt.BIOMETRIC_ERROR_HW_NOT_PRESENT ||
                            code == BiometricPrompt.BIOMETRIC_ERROR_HW_UNAVAILABLE ||
                            code == BiometricPrompt.BIOMETRIC_ERROR_NO_BIOMETRICS
                        finish(if (gone) UNAVAILABLE else FAILED)
                    }

                    // A finger that did not match: the prompt stays open and
                    // the user tries again, so there is nothing to report.
                },
            )
        } catch (e: Exception) {
            finish(UNAVAILABLE)
        }
    }

    /** Closes an open prompt. Called when the activity goes away. */
    fun close() {
        cancel?.cancel()
        cancel = null
    }

    companion object {
        const val SUCCESS = "success"
        const val FAILED = "failed"
        const val UNAVAILABLE = "unavailable"
    }
}
