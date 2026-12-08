package com.example.device_auditor

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec

/**
 * Where captures live on Android and how they are protected.
 *
 * Every capture is one file in the app's private storage, sealed with
 * AES-256-GCM. The data key is random, made on first use, and kept on disk
 * only wrapped by a key that lives in the Android Keystore and cannot be
 * exported. So a copy of the files without this device's Keystore cannot be
 * opened, and the capture service can store frames while the app's own lock
 * screen is up.
 *
 * File layout: "DAK1", a 12 byte nonce, then ciphertext and the 16 byte tag.
 * The tag is a version: a new layout gets a new tag.
 */
class CaptureStore(private val context: Context) {
    val directory: File get() = File(context.filesDir, DIRECTORY)

    /** Thrown for a file that is not a capture this device can open. */
    class DamagedCaptureException(message: String) : IOException(message)

    /** Seals [image], stores it under its final name, returns that name. */
    @Throws(IOException::class)
    fun put(takenAtMs: Long, width: Int, height: Int, settings: CaptureSettings, image: ByteArray): String {
        val sealed = seal(image)
        val name = CaptureNames.format(
            takenAtMs, width, height, settings.quality, settings.scalePercent,
            sealed.size.toLong(), EXTENSION,
        )
        val dir = directory
        if (!dir.isDirectory && !dir.mkdirs() && !dir.isDirectory) {
            throw IOException("cannot create ${dir.name}")
        }
        // Written under another name, forced to disk, then renamed: a reader
        // never sees half a file, and a crash leaves only a .tmp to remove.
        val temporary = File(dir, name + CaptureNames.TEMPORARY_SUFFIX)
        try {
            FileOutputStream(temporary).use { out ->
                out.write(sealed)
                out.fd.sync()
            }
            if (!temporary.renameTo(File(dir, name))) throw IOException("rename failed")
        } catch (e: IOException) {
            temporary.delete()
            throw e
        }
        return name
    }

    /**
     * The picture inside the [sealed] bytes of one capture file. The Dart
     * side lists, reads and deletes the files itself; only this step needs
     * the key, so only this step is done here.
     */
    @Throws(DamagedCaptureException::class)
    fun open(sealed: ByteArray): ByteArray {
        if (sealed.size < MAGIC.size + NONCE_BYTES + TAG_BYTES) throw DamagedCaptureException("too short")
        for (i in MAGIC.indices) {
            if (sealed[i] != MAGIC[i]) throw DamagedCaptureException("unknown layout")
        }
        try {
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(
                Cipher.DECRYPT_MODE, dataKey(),
                GCMParameterSpec(TAG_BYTES * 8, sealed, MAGIC.size, NONCE_BYTES),
            )
            val start = MAGIC.size + NONCE_BYTES
            return cipher.doFinal(sealed, start, sealed.size - start)
        } catch (e: java.security.GeneralSecurityException) {
            throw DamagedCaptureException("cannot be opened: ${e.javaClass.simpleName}")
        }
    }

    /** Removes files a crash left half written. Called when the app starts. */
    fun removeLeftovers() {
        directory.listFiles { file -> file.name.endsWith(CaptureNames.TEMPORARY_SUFFIX) }
            ?.forEach { it.delete() }
    }

    /**
     * One retention pass: deletes what the shared rule says. Returns the
     * number of files deleted and the bytes freed.
     */
    fun sweep(maxAgeMs: Long, maxTotalBytes: Long?): Pair<Int, Long> {
        val names = directory.list() ?: return 0 to 0L
        val doomed = RetentionPlanner.namesToDelete(
            AppClock.nowMs(), maxAgeMs, maxTotalBytes, names.asIterable(),
        )
        var deleted = 0
        var freed = 0L
        for (name in doomed) {
            if (File(directory, name).delete()) {
                deleted++
                freed += CaptureNames.parse(name)?.bytes ?: 0L
            }
        }
        return deleted to freed
    }

    private fun seal(plain: ByteArray): ByteArray {
        val nonce = ByteArray(NONCE_BYTES).also(random::nextBytes)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, dataKey(), GCMParameterSpec(TAG_BYTES * 8, nonce))
        val body = cipher.doFinal(plain)
        return ByteArray(MAGIC.size + NONCE_BYTES + body.size).also {
            System.arraycopy(MAGIC, 0, it, 0, MAGIC.size)
            System.arraycopy(nonce, 0, it, MAGIC.size, NONCE_BYTES)
            System.arraycopy(body, 0, it, MAGIC.size + NONCE_BYTES, body.size)
        }
    }

    /**
     * The data key, unwrapped once per process and then kept in memory, so a
     * capture costs one fast in-process AES pass and no Keystore call.
     */
    private fun dataKey(): SecretKey {
        cachedKey?.let { return it }
        synchronized(lock) {
            cachedKey?.let { return it }
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val wrapped = prefs.getString(PREF_WRAPPED_KEY, null)
            val raw: ByteArray
            if (wrapped == null) {
                raw = ByteArray(KEY_BYTES).also(random::nextBytes)
                val cipher = Cipher.getInstance(TRANSFORMATION)
                cipher.init(Cipher.ENCRYPT_MODE, wrappingKey())
                val blob = cipher.iv + cipher.doFinal(raw)
                // commit, not apply: the key must be on disk before the first
                // capture sealed with it is.
                check(
                    prefs.edit()
                        .putString(PREF_WRAPPED_KEY, Base64.encodeToString(blob, Base64.NO_WRAP))
                        .commit(),
                ) { "data key not saved" }
            } else {
                val blob = Base64.decode(wrapped, Base64.NO_WRAP)
                val cipher = Cipher.getInstance(TRANSFORMATION)
                cipher.init(
                    Cipher.DECRYPT_MODE, wrappingKey(),
                    GCMParameterSpec(TAG_BYTES * 8, blob, 0, NONCE_BYTES),
                )
                raw = cipher.doFinal(blob, NONCE_BYTES, blob.size - NONCE_BYTES)
            }
            return SecretKeySpec(raw, "AES").also { cachedKey = it }
        }
    }

    private fun wrappingKey(): SecretKey {
        val keyStore = KeyStore.getInstance(KEYSTORE).apply { load(null) }
        (keyStore.getKey(KEY_ALIAS, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE)
        generator.init(
            KeyGenParameterSpec.Builder(
                KEY_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(KEY_BYTES * 8)
                .build(),
        )
        return generator.generateKey()
    }

    companion object {
        const val DIRECTORY = "captures"
        const val EXTENSION = "webp"

        private const val PREFS = "auditor_native"
        private const val PREF_WRAPPED_KEY = "capture_key_v1"
        private const val KEYSTORE = "AndroidKeyStore"
        private const val KEY_ALIAS = "auditor_capture_wrap_v1"
        private const val TRANSFORMATION = "AES/GCM/NoPadding"
        private const val KEY_BYTES = 32
        private const val NONCE_BYTES = 12
        private const val TAG_BYTES = 16
        private val MAGIC = byteArrayOf(0x44, 0x41, 0x4B, 0x31) // "DAK1"

        private val random = SecureRandom()
        private val lock = Any()

        @Volatile
        private var cachedKey: SecretKey? = null
    }
}
