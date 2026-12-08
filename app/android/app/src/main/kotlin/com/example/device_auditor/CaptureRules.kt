package com.example.device_auditor

/**
 * The rules the Android side shares with the Dart core: how a stored capture
 * is named, and which captures the retention pass deletes.
 *
 * This file has no Android import on purpose. It is pinned by a plain JVM
 * test to the same reference files (`seed/golden/`) as the Dart
 * implementation, so the two cannot drift apart unnoticed. When a rule
 * changes, change the reference file first, then both implementations.
 */
data class CaptureName(
    val name: String,
    val takenAtMs: Long,
    val width: Int,
    val height: Int,
    val quality: Int,
    val scalePercent: Int,
    val bytes: Long,
    val extension: String,
)

object CaptureNames {
    private val pattern = Regex(
        "^cap1_(\\d{1,15})_(\\d{1,5})x(\\d{1,5})_q(\\d{1,3})_s(\\d{1,3})_b(\\d{1,12})\\.([a-z0-9]{1,5})$",
    )
    private val extensions = setOf("webp", "jpg", "png")

    /** Files being written carry this suffix until they are complete. */
    const val TEMPORARY_SUFFIX = ".tmp"

    fun format(
        takenAtMs: Long,
        width: Int,
        height: Int,
        quality: Int,
        scalePercent: Int,
        bytes: Long,
        extension: String,
    ): String = "cap1_${takenAtMs}_${width}x${height}_q${quality}_s${scalePercent}_b$bytes.$extension"

    /** The parts of a stored name, or null for anything that is not one. */
    fun parse(name: String): CaptureName? {
        val match = pattern.matchEntire(name) ?: return null
        val (time, width, height, quality, scale, bytes, extension) = match.destructured
        if (extension !in extensions) return null
        val w = width.toInt()
        val h = height.toInt()
        val q = quality.toInt()
        val s = scale.toInt()
        if (w == 0 || h == 0) return null
        if (q < 1 || q > 100 || s < 1 || s > 100) return null
        return CaptureName(name, time.toLong(), w, h, q, s, bytes.toLong(), extension)
    }
}

object RetentionPlanner {
    /**
     * The names to delete: everything older than [maxAgeMs], then the oldest
     * of the rest until what remains fits in [maxTotalBytes]. A capture
     * exactly as old as the limit is kept. Names that are not captures are
     * never returned.
     */
    fun namesToDelete(
        nowMs: Long,
        maxAgeMs: Long,
        maxTotalBytes: Long?,
        names: Iterable<String>,
    ): List<String> {
        val sorted = names.mapNotNull(CaptureNames::parse)
            .sortedWith(compareBy<CaptureName> { it.takenAtMs }.thenBy { it.name })
        val delete = ArrayList<String>()
        val kept = ArrayList<CaptureName>()
        var keptBytes = 0L
        for (capture in sorted) {
            if (nowMs - capture.takenAtMs > maxAgeMs) {
                delete.add(capture.name)
            } else {
                kept.add(capture)
                keptBytes += capture.bytes
            }
        }
        if (maxTotalBytes != null) {
            var first = 0
            while (keptBytes > maxTotalBytes && first < kept.size) {
                delete.add(kept[first].name)
                keptBytes -= kept[first].bytes
                first++
            }
        }
        return delete
    }
}

/** The settings of a capture session, as the Dart side sends them. */
data class CaptureSettings(val intervalSeconds: Int, val quality: Int, val scalePercent: Int) {
    /** The size a screen of [width] by [height] is captured at. Never zero. */
    fun scaled(width: Int, height: Int): Pair<Int, Int> {
        fun side(value: Int) = maxOf(1, Math.round(value * scalePercent / 100.0).toInt())
        return side(width) to side(height)
    }
}

/**
 * The one place the native side reads the time. Tests replace [source];
 * nothing else calls the system clock.
 */
object AppClock {
    @Volatile
    var source: () -> Long = System::currentTimeMillis

    fun nowMs(): Long = source()
}
