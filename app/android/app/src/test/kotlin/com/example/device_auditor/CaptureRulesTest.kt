package com.example.device_auditor

import java.io.File
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Pins the Kotlin copy of the shared rules to the reference files in
 * `seed/golden/`, the same files the Dart core is tested against. A case is
 * never edited to make this test pass.
 */
class CaptureRulesTest {
    private fun golden(name: String): JSONObject {
        var dir: File? = File("").absoluteFile
        while (dir != null) {
            val candidate = File(dir, "seed/golden/$name")
            if (candidate.isFile) return JSONObject(candidate.readText(Charsets.UTF_8))
            dir = dir.parentFile
        }
        error("seed/golden/$name not found above ${File("").absolutePath}")
    }

    private fun JSONArray.objects() = (0 until length()).map { getJSONObject(it) }
    private fun JSONArray.strings() = (0 until length()).map { getString(it) }

    @Test
    fun retentionAnswersEveryReferenceCase() {
        val cases = golden("retention_vectors.json").getJSONArray("cases").objects()
        assertTrue("reference file has cases", cases.size >= 8)
        for (case in cases) {
            val cap = if (case.isNull("maxTotalBytes")) null else case.getLong("maxTotalBytes")
            val actual = RetentionPlanner.namesToDelete(
                nowMs = case.getLong("nowMs"),
                maxAgeMs = case.getLong("maxAgeMs"),
                maxTotalBytes = cap,
                names = case.getJSONArray("files").strings(),
            )
            assertEquals(
                case.getString("name"),
                case.getJSONArray("delete").strings().sorted(),
                actual.sorted(),
            )
        }
    }

    @Test
    fun validNamesAreReadAndWrittenBackUnchanged() {
        val valid = golden("capture_names.json").getJSONArray("valid").objects()
        assertTrue(valid.isNotEmpty())
        for (case in valid) {
            val name = case.getString("name")
            val parsed = CaptureNames.parse(name)
            assertNotNull(name, parsed)
            parsed!!
            assertEquals(name, case.getLong("takenAtMs"), parsed.takenAtMs)
            assertEquals(name, case.getInt("width"), parsed.width)
            assertEquals(name, case.getInt("height"), parsed.height)
            assertEquals(name, case.getInt("quality"), parsed.quality)
            assertEquals(name, case.getInt("scalePercent"), parsed.scalePercent)
            assertEquals(name, case.getLong("bytes"), parsed.bytes)
            assertEquals(name, case.getString("extension"), parsed.extension)
            assertEquals(
                name,
                CaptureNames.format(
                    parsed.takenAtMs, parsed.width, parsed.height, parsed.quality,
                    parsed.scalePercent, parsed.bytes, parsed.extension,
                ),
            )
        }
    }

    @Test
    fun everythingElseIsNotACapture() {
        val invalid = golden("capture_names.json").getJSONArray("invalid")
        assertTrue(invalid.length() >= 10)
        for (i in 0 until invalid.length()) {
            val entry = invalid.get(i)
            val name = if (entry is JSONObject) entry.getString("name") else entry.toString()
            assertNull("should not parse: [$name]", CaptureNames.parse(name))
        }
    }

    @Test
    fun scalingMatchesTheDartRule() {
        assertEquals(648 to 1440, CaptureSettings(30, 65, 60).scaled(1080, 2400))
        assertEquals(1080 to 2400, CaptureSettings(30, 65, 100).scaled(1080, 2400))
        assertEquals(1 to 1, CaptureSettings(30, 65, 25).scaled(1, 1))
        // Halves round up, as in Dart.
        assertEquals(3 to 3, CaptureSettings(30, 65, 50).scaled(5, 5))
    }
}
