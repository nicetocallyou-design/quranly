package com.nuckdesign.quranly

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class SchedulerTest {
    private fun config(extra: String) = Config(JSONObject("""{"lat":-5.1477,"lng":119.4327,"method":"KEMENAG",$extra}"""))
    private val now = 1_798_000_000_000L

    @Test
    fun noDuplicateRequestCodes() {
        val plan = Scheduler.plan(config(""""adhanOn":true,"preMinutes":10,"sessionReminder":true,"sessions":["fajr","dhuhr","asr","tarawih"],"quranReminder":1200"""), now) { false }
        assertEquals(plan.size, plan.map { it.code }.toSet().size)
        assertTrue(plan.all { it.at > now })
        assertTrue(plan.none { it.prayer == "tarawih" })
        assertTrue(plan.any { it.kind == "session" && it.prayer == "isha" })
    }

    @Test
    fun tarawihSessionOnlyInRamadan() {
        val cfg = config(""""sessionReminder":true,"sessions":["tarawih"]""")
        assertTrue(Scheduler.plan(cfg, now) { true }.any { it.prayer == "tarawih" })
    }

    @Test
    fun disabledPrayerHasNoAlarmWhenNotificationsOff() {
        val plan = Scheduler.plan(config(""""adhanOn":true,"prayerNotif":false,"adhanPrayers":{"asr":false}"""), now)
        assertTrue(plan.isNotEmpty())
        assertTrue(plan.none { it.prayer == "asr" })
    }

    @Test
    fun globalOffSchedulesNothingWithoutNotifications() {
        assertTrue(Scheduler.plan(config(""""adhanOn":false,"prayerNotif":false"""), now).isEmpty())
    }
}
