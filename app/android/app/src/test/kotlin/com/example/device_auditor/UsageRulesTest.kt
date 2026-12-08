package com.example.device_auditor

import android.app.usage.UsageEvents
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class UsageRulesTest {
    @Test
    fun theNumbersAreTheSystemsOwn() {
        assertEquals(UsageEvents.Event.ACTIVITY_RESUMED, UsageRules.ACTIVITY_RESUMED)
        assertEquals(UsageEvents.Event.ACTIVITY_PAUSED, UsageRules.ACTIVITY_PAUSED)
        assertEquals(UsageEvents.Event.ACTIVITY_STOPPED, UsageRules.ACTIVITY_STOPPED)
        assertEquals(UsageEvents.Event.SCREEN_INTERACTIVE, UsageRules.SCREEN_INTERACTIVE)
        assertEquals(UsageEvents.Event.SCREEN_NON_INTERACTIVE, UsageRules.SCREEN_NON_INTERACTIVE)
        assertEquals(UsageEvents.Event.DEVICE_SHUTDOWN, UsageRules.DEVICE_SHUTDOWN)
        assertEquals(UsageEvents.Event.DEVICE_STARTUP, UsageRules.DEVICE_STARTUP)
    }

    @Test
    fun eventsAreNamedAsTheDartSideExpects() {
        assertEquals("foreground", UsageRules.nameOf(UsageRules.ACTIVITY_RESUMED))
        assertEquals("background", UsageRules.nameOf(UsageRules.ACTIVITY_PAUSED))
        assertEquals("screenOn", UsageRules.nameOf(UsageRules.SCREEN_INTERACTIVE))
        assertEquals("screenOff", UsageRules.nameOf(UsageRules.SCREEN_NON_INTERACTIVE))
        assertEquals("shutdown", UsageRules.nameOf(UsageRules.DEVICE_SHUTDOWN))
        assertEquals("startup", UsageRules.nameOf(UsageRules.DEVICE_STARTUP))
    }

    /**
     * Moving between two screens of one app logs paused, resumed and then,
     * late, stopped. If "stopped" were read as leaving the front, the app
     * still in front would lose its session.
     */
    @Test
    fun aScreenThatStoppedIsNotAnAppThatLeft() {
        assertNull(UsageRules.nameOf(UsageRules.ACTIVITY_STOPPED))
        val names = listOf(
            UsageRules.ACTIVITY_PAUSED,
            UsageRules.ACTIVITY_RESUMED,
            UsageRules.ACTIVITY_STOPPED,
        ).mapNotNull(UsageRules::nameOf)
        assertEquals(listOf("background", "foreground"), names)
    }

    @Test
    fun eventsTheAppDoesNotUseAreIgnored() {
        for (type in listOf(0, 5, 7, 8, 11, 12, 17, 18, 19, 20, 99)) {
            assertNull("event $type", UsageRules.nameOf(type))
        }
    }

    @Test
    fun onlyAppEventsCarryAnApp() {
        assertTrue(UsageRules.hasApp("foreground"))
        assertTrue(UsageRules.hasApp("background"))
        assertFalse(UsageRules.hasApp("screenOff"))
        assertFalse(UsageRules.hasApp("startup"))
    }
}
