package com.example.quran_app

import org.json.JSONArray
import org.json.JSONObject
import java.time.DateTimeException
import java.time.LocalDate
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone
import kotlin.math.abs

object AlertPlanner {

    const val MAX_DAYS = 7
    const val CODE_DAYS = MAX_DAYS + 1
    const val ADHAN_BASE = 200
    const val REMINDER_BASE = 300
    const val HEAL_REQUEST_CODE = 298
    const val TEST_REQUEST_CODE = 299
    const val LATE_THRESHOLD_MS = 30 * 60_000L
    const val CLOCK_DRIFT_MS = 2 * 60_000L
    const val MISS_MARGIN_MS = 35 * 60_000L
    const val REACH_MS = 24 * 60 * 60_000L
    const val PRUNE_MS = 48 * 60 * 60_000L
    const val ISHA_FALLBACK_MS = 6 * 60 * 60_000L
    val PRAYERS = listOf("fajr", "dhuhr", "asr", "maghrib", "isha")
    const val JUMUAH = "jumuah"
    const val PLAYBACK_CHANNEL = "prayer_adhan_channel"
    const val ALERT_TONE_CHANNEL = "prayer_alert_tone_v2"
    const val ALERT_VIBRATE_CHANNEL = "prayer_alert_vibrate_v2"
    const val ALERT_SILENT_CHANNEL = "prayer_alert_silent_v2"
    const val REMINDER_TONE_CHANNEL = "prayer_reminder_tone_v2"
    const val REMINDER_VIBRATE_CHANNEL = "prayer_reminder_channel"
    const val REMINDER_SILENT_CHANNEL = "prayer_reminder_silent_v2"

    const val ACTION_APP_DETAILS = "android.settings.APPLICATION_DETAILS_SETTINGS"
    const val ACTION_NOTIFICATION_SETTINGS = "android.settings.APP_NOTIFICATION_SETTINGS"
    const val ACTION_EXACT_ALARM = "android.settings.REQUEST_SCHEDULE_EXACT_ALARM"
    const val ACTION_EXACT_ALARM_GRANTED = "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED"
    const val ACTION_BATTERY_SETTINGS = "android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS"
    const val ACTION_CHANNEL_SETTINGS = "android.settings.CHANNEL_NOTIFICATION_SETTINGS"
    const val EXTRA_APP_PACKAGE = "android.provider.extra.APP_PACKAGE"
    const val EXTRA_CHANNEL_ID = "android.provider.extra.CHANNEL_ID"
    private const val MIUI_SECURITY = "com.miui.securitycenter"
    private const val MIUI_POWER = "com.miui.powerkeeper"
    private val XIAOMI_BRANDS = setOf("xiaomi", "redmi", "poco")

    private val CANONICAL = listOf("fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha")
    private val EVENING = setOf("maghrib", "isha")
    private const val EVENING_ENDS_HOUR = 6
    private val DATE = Regex("""(\d{4})-(\d{2})-(\d{2})""")
    private val TIME = Regex("""(\d{1,2}):(\d{2})""")

    data class Day(val date: String, val timings: Map<String, String>)
    data class AdhanSpec(val sound: String, val ringInSilent: Boolean)
    data class ReminderSpec(val minutes: Int, val reminderSound: String)
    data class AdhanSnapshot(val days: List<Day>, val alerts: Map<String, AdhanSpec>, val localeCode: String, val legacy: Boolean)
    data class ReminderSnapshot(val days: List<Day>, val reminders: Map<String, ReminderSpec>, val localeCode: String, val legacy: Boolean)
    data class PlannedAlarm(val key: String, val prayer: String, val requestCode: Int, val triggerAt: Long, val prayerAt: Long, val nextAt: Long)
    data class ArmedEntry(val triggerAt: Long, val armedAt: Long)
    data class Record(val outcome: Outcome, val triggerAt: Long, val lateMinutes: Int = 0)
    data class Miss(val prayer: String, val at: Long, val lateMinutes: Int = 0)
    data class Slot(val requestCode: Int, val key: String, val triggerAt: Long)
    data class SlotPlan(val cancel: List<Int>, val slots: List<Slot>)
    data class IntentSpec(val action: String?, val pkg: String?, val cls: String?, val extras: Map<String, String>)
    data class OsState(
        val notificationsEnabled: Boolean, val channelBlocked: Boolean, val exactAlarmsAllowed: Boolean,
        val batteryUnrestricted: Boolean, val isXiaomi: Boolean,
    )

    enum class Outcome { FIRED, LATE, SKIPPED, MISSED }
    enum class Route { SKIP, LATE, MISSED, DELIVER }

    fun key(date: String, prayer: String) = "$date/$prayer"

    fun keyFor(triggerAt: Long, prayer: String, zone: TimeZone): String {
        val c = Calendar.getInstance(zone).apply { timeInMillis = triggerAt }
        val date = String.format(Locale.US, "%04d-%02d-%02d", c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH))
        return key(date, prayer)
    }

    fun labelKey(prayer: String, at: Long, zone: TimeZone): String {
        val friday = Calendar.getInstance(zone).apply { timeInMillis = at }.get(Calendar.DAY_OF_WEEK) == Calendar.FRIDAY
        return if (friday && prayer == "dhuhr") JUMUAH else prayer
    }

    fun prayerAt(day: Day, prayer: String, zone: TimeZone): Long? {
        val d = DATE.matchEntire(day.date) ?: return null
        val t = TIME.matchEntire(day.timings[prayer] ?: return null) ?: return null
        val (year, month, dom) = d.destructured
        val (h, m) = t.destructured
        val hour = h.toInt()
        val minute = m.toInt()
        if (hour > 23 || minute > 59) return null
        try {
            LocalDate.of(year.toInt(), month.toInt(), dom.toInt())
        } catch (e: DateTimeException) {
            return null
        }
        val afterMidnight = prayer in EVENING && hour < EVENING_ENDS_HOUR
        return Calendar.getInstance(zone).apply {
            clear()
            set(year.toInt(), month.toInt() - 1, dom.toInt() + if (afterMidnight) 1 else 0, hour, minute, 0)
        }.timeInMillis
    }

    fun requestCode(base: Int, date: String, prayerIndex: Int) =
        base + Math.floorMod(LocalDate.parse(date).toEpochDay(), CODE_DAYS.toLong()).toInt() * 10 + prayerIndex

    private fun epochDay(date: String) = try {
        LocalDate.parse(date).toEpochDay()
    } catch (e: DateTimeException) {
        null
    }

    private fun window(sorted: List<Day>, now: Long, zone: TimeZone, live: (Day) -> Boolean): List<Day> {
        val c = Calendar.getInstance(zone).apply { timeInMillis = now - LATE_THRESHOLD_MS }
        val today = LocalDate.of(c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH)).toEpochDay()
        val start = if (sorted.any { epochDay(it.date) == today - 1 && live(it) }) today - 1 else today
        return sorted.filter { d -> epochDay(d.date)?.let { it - start in 0L until CODE_DAYS } == true && live(d) }.take(MAX_DAYS)
    }

    fun planAdhans(days: List<Day>, alerts: Map<String, AdhanSpec>, now: Long, zone: TimeZone): List<PlannedAlarm> {
        val sorted = days.distinctBy { it.date }.sortedBy { it.date }
        val chosen = window(sorted, now, zone) { d -> PRAYERS.any { p -> alerts.containsKey(p) && (prayerAt(d, p, zone) ?: 0L) > now } }
        return chosen.flatMap { d ->
            PRAYERS.mapIndexedNotNull { i, p ->
                val at = prayerAt(d, p, zone)
                if (!alerts.containsKey(p) || at == null || at <= now) null
                else PlannedAlarm(key(d.date, p), p, requestCode(ADHAN_BASE, d.date, i), at, at, nextAt(sorted, d, p, at, zone))
            }
        }
    }

    fun planReminders(days: List<Day>, reminders: Map<String, ReminderSpec>, now: Long, zone: TimeZone): List<PlannedAlarm> {
        val valid = reminders.filterValues { it.minutes > 0 }
        fun trigger(d: Day, p: String): Pair<Long, Long>? {
            val spec = valid[p] ?: return null
            val at = prayerAt(d, p, zone) ?: return null
            return (at - spec.minutes * 60_000L) to at
        }
        val sorted = days.distinctBy { it.date }.sortedBy { it.date }
        val chosen = window(sorted, now, zone) { d -> PRAYERS.any { p -> (trigger(d, p)?.first ?: 0L) > now } }
        return chosen.flatMap { d ->
            PRAYERS.mapIndexedNotNull { i, p ->
                val (at, prayerTime) = trigger(d, p) ?: return@mapIndexedNotNull null
                if (at <= now) null
                else PlannedAlarm(key(d.date, p), p, requestCode(REMINDER_BASE, d.date, i), at, prayerTime, prayerTime)
            }
        }
    }

    private fun nextAt(sorted: List<Day>, d: Day, p: String, at: Long, zone: TimeZone): Long {
        val later = CANONICAL.drop(CANONICAL.indexOf(p) + 1).firstNotNullOfOrNull { prayerAt(d, it, zone) }
        if (later != null) return later
        val tomorrow = sorted.getOrNull(sorted.indexOf(d) + 1)?.let { prayerAt(it, "fajr", zone) }
        return tomorrow?.takeIf { it > at && it - at < REACH_MS } ?: (at + ISHA_FALLBACK_MS)
    }

    fun staleRequestCodes(base: Int, armed: Set<Int>) =
        (0 until CODE_DAYS).flatMap { day -> PRAYERS.indices.map { base + day * 10 + it } }.filter { it !in armed }

    fun planSlots(base: Int, plan: List<PlannedAlarm>, previous: List<Slot>, recorded: Set<String>, now: Long): SlotPlan {
        val planned = plan.map { it.requestCode }.toSet()
        val keys = plan.map { it.key }.toSet()
        val pending = previous.filter {
            it.requestCode !in planned && it.key !in keys && it.triggerAt > now - LATE_THRESHOLD_MS && it.triggerAt <= now && it.key !in recorded
        }
        return SlotPlan(
            staleRequestCodes(base, planned + pending.map { it.requestCode }),
            plan.map { Slot(it.requestCode, it.key, it.triggerAt) } + pending,
        )
    }

    fun clockMoved(nowWall: Long, nowElapsed: Long, armedAt: Long?, armedElapsed: Long?): Boolean {
        if (armedAt == null || armedElapsed == null || nowElapsed < armedElapsed) return false
        return abs((nowWall - armedAt) - (nowElapsed - armedElapsed)) > CLOCK_DRIFT_MS
    }

    fun route(
        notificationsEnabled: Boolean, channelBlocked: Boolean, nowWall: Long, nowElapsed: Long,
        triggerAt: Long, nextAt: Long?, armedAt: Long?, armedElapsed: Long?,
    ): Route {
        if (!notificationsEnabled || channelBlocked) return Route.SKIP
        if (nowWall - triggerAt <= LATE_THRESHOLD_MS) return Route.DELIVER
        if (clockMoved(nowWall, nowElapsed, armedAt, armedElapsed)) return Route.SKIP
        return if (nowWall < (nextAt ?: (triggerAt + LATE_THRESHOLD_MS))) Route.LATE else Route.MISSED
    }

    fun plays(sound: String, ringInSilent: Boolean, audible: Boolean) = sound == "adhan" && (ringInSilent || audible)

    fun deliveryChannel(sound: String, playing: Boolean) = when {
        playing -> PLAYBACK_CHANNEL
        sound == "vibrate" -> ALERT_VIBRATE_CHANNEL
        sound == "silent" -> ALERT_SILENT_CHANNEL
        else -> ALERT_TONE_CHANNEL
    }

    fun routeChannels(sound: String, ringInSilent: Boolean) = when {
        sound != "adhan" -> setOf(deliveryChannel(sound, false))
        ringInSilent -> setOf(PLAYBACK_CHANNEL)
        else -> setOf(PLAYBACK_CHANNEL, ALERT_TONE_CHANNEL)
    }

    fun reminderChannel(reminderSound: String) = when (reminderSound) {
        "tone" -> REMINDER_TONE_CHANNEL
        "silent" -> REMINDER_SILENT_CHANNEL
        else -> REMINDER_VIBRATE_CHANNEL
    }

    fun clipFor(prayer: String) = if (prayer == "fajr") "fajr_adhan" else "normal_adhan"

    fun detectMisses(
        armed: Map<String, ArmedEntry>, records: Map<String, Record>, lastCheckedAt: Long,
        lastBootHandledAt: Long, lastClockChangeAt: Long, now: Long,
    ): List<Miss> {
        val from = maxOf(lastCheckedAt, lastBootHandledAt, lastClockChangeAt, now - REACH_MS)
        val to = now - MISS_MARGIN_MS
        val silent = armed.filter { (k, e) -> e.armedAt < e.triggerAt && e.triggerAt > from && e.triggerAt <= to && k !in records }
            .map { (k, e) -> Miss(k.substringAfter('/'), e.triggerAt) }
        val recorded = records.filter { (_, r) -> r.outcome == Outcome.MISSED && r.triggerAt > lastCheckedAt }
            .map { (k, r) -> Miss(k.substringAfter('/'), r.triggerAt) }
        return (silent + recorded).sortedByDescending { it.at }
    }

    fun lateSince(records: Map<String, Record>, lastCheckedAt: Long) =
        records.filter { (_, r) -> r.outcome == Outcome.LATE && r.triggerAt > lastCheckedAt }
            .map { (k, r) -> Miss(k.substringAfter('/'), r.triggerAt, r.lateMinutes) }
            .sortedByDescending { it.at }

    fun isXiaomi(manufacturer: String?, brand: String?) =
        listOf(manufacturer, brand).any { it?.lowercase(Locale.ROOT) in XIAOMI_BRANDS }

    fun statusChannels(alerts: Map<String, AdhanSpec>) =
        alerts.values.flatMap { routeChannels(it.sound, it.ringInSilent) }.toSet()

    val ALERT_CHANNELS = setOf(PLAYBACK_CHANNEL, ALERT_TONE_CHANNEL, ALERT_VIBRATE_CHANNEL, ALERT_SILENT_CHANNEL)

    fun neededChannels(alerts: Map<String, AdhanSpec>, reminders: Map<String, ReminderSpec>) =
        statusChannels(alerts) + reminders.values.filter { it.minutes > 0 }.map { reminderChannel(it.reminderSound) }

    fun exactAlarmsAllowed(sdk: Int, canScheduleExact: () -> Boolean) = if (sdk >= 31) canScheduleExact() else true

    fun rearmOnExactGrant(action: String?, sdk: Int, canScheduleExact: () -> Boolean) =
        action == ACTION_EXACT_ALARM_GRANTED && exactAlarmsAllowed(sdk, canScheduleExact)

    fun ackCheckpoint(current: Long?, upTo: Long) = maxOf(current ?: upTo, upTo)

    fun statusMap(
        os: OsState, usesAlarmClock: Boolean, scheduledUntil: Long?, snapshotUntil: String?,
        missed: List<Miss>, late: List<Miss>, blockedChannels: Map<String, String> = emptyMap(),
        blockedUnusedChannels: Map<String, String> = emptyMap(), stripChannel: String? = null,
    ): Map<String, Any?> {
        fun channels(named: Map<String, String>) = named.map { (id, name) -> mapOf("id" to id, "name" to name) }
        fun entries(list: List<Miss>) = list.map { mapOf("prayer" to it.prayer, "at" to it.at, "lateMinutes" to it.lateMinutes) }
        return mapOf(
            "notificationsEnabled" to os.notificationsEnabled,
            "channelBlocked" to os.channelBlocked,
            "blockedChannels" to channels(blockedChannels),
            "blockedUnusedChannels" to channels(blockedUnusedChannels),
            "blockedStripChannel" to stripChannel,
            "exactAlarmsAllowed" to os.exactAlarmsAllowed,
            "batteryUnrestricted" to os.batteryUnrestricted,
            "isXiaomi" to os.isXiaomi,
            "usesAlarmClock" to usesAlarmClock,
            "scheduledUntil" to scheduledUntil,
            "snapshotUntil" to snapshotUntil,
            "missed" to entries(missed),
            "late" to entries(late),
        )
    }

    fun settingsCandidates(target: String, packageName: String, label: String, sdk: Int, channel: String? = null): List<IntentSpec> {
        val notifications = listOf(IntentSpec(ACTION_NOTIFICATION_SETTINGS, null, null, mapOf(EXTRA_APP_PACKAGE to packageName))).filter { sdk >= 26 }
        val battery = IntentSpec(ACTION_BATTERY_SETTINGS, null, null, emptyMap())
        val specific = when (target) {
            "notifications" -> notifications
            "channel" -> listOfNotNull(channel)
                .filter { sdk >= 26 }
                .map { IntentSpec(ACTION_CHANNEL_SETTINGS, null, null, mapOf(EXTRA_APP_PACKAGE to packageName, EXTRA_CHANNEL_ID to it)) } + notifications
            "exactAlarm" -> listOf(IntentSpec(ACTION_EXACT_ALARM, packageName, null, emptyMap()))
            "battery" -> listOf(battery)
            "autostart" -> listOf(
                IntentSpec(null, MIUI_SECURITY, "com.miui.permcenter.autostart.AutoStartManagementActivity", emptyMap()),
                IntentSpec(null, MIUI_SECURITY, "com.miui.permcenter.permissions.PermissionsEditorActivity", mapOf("extra_pkgname" to packageName)),
            )
            "xiaomiBattery" -> listOf(
                IntentSpec(
                    null, MIUI_POWER, "com.miui.powerkeeper.ui.HiddenAppsConfigActivity",
                    mapOf("package_name" to packageName, "package_label" to label),
                ),
                battery,
            )
            else -> emptyList()
        }
        return specific + IntentSpec(ACTION_APP_DETAILS, packageName, null, emptyMap())
    }

    fun pruneArmed(armed: Map<String, ArmedEntry>, now: Long) = armed.filterValues { it.triggerAt >= now - PRUNE_MS }

    fun pruneRecords(records: Map<String, Record>, now: Long) = records.filterValues { it.triggerAt >= now - PRUNE_MS }

    fun snapshotUntil(days: List<Day>) = days.map { it.date }.filter { DATE.matches(it) }.maxOrNull()

    fun parseAdhanSnapshot(json: String): AdhanSnapshot {
        val obj = JSONObject(json)
        val days = parseDays(obj.getJSONArray("days"))
        val alertsObj = obj.optJSONObject("alerts")
        val alerts = if (alertsObj != null) {
            alertsObj.keys().asSequence().mapNotNull { p ->
                val a = alertsObj.optJSONObject(p) ?: return@mapNotNull null
                p to AdhanSpec(a.optString("sound", "adhan"), a.optBoolean("ringInSilent", false))
            }.toMap()
        } else {
            PRAYERS.filter { p -> days.any { it.timings.containsKey(p) } }.associateWith { AdhanSpec("adhan", true) }
        }
        return AdhanSnapshot(days, alerts, obj.optString("locale", "en"), alertsObj == null)
    }

    fun parseReminderSnapshot(json: String): ReminderSnapshot {
        val obj = JSONObject(json)
        val days = parseDays(obj.getJSONArray("days"))
        val remindersObj = obj.optJSONObject("reminders") ?: JSONObject()
        var legacy = false
        val reminders = remindersObj.keys().asSequence().mapNotNull { p ->
            when (val v = remindersObj.get(p)) {
                is Number -> {
                    legacy = true
                    p to ReminderSpec(v.toInt(), "vibrate")
                }
                is JSONObject -> p to ReminderSpec(v.optInt("minutes", 0), v.optString("reminderSound", "vibrate"))
                else -> null
            }
        }.toMap()
        return ReminderSnapshot(days, reminders, obj.optString("locale", "en"), legacy)
    }

    fun encodeAdhanSnapshot(snapshot: AdhanSnapshot): String {
        val alerts = JSONObject()
        for ((p, a) in snapshot.alerts) alerts.put(p, JSONObject().put("sound", a.sound).put("ringInSilent", a.ringInSilent))
        return JSONObject().put("days", encodeDays(snapshot.days)).put("alerts", alerts).put("locale", snapshot.localeCode).toString()
    }

    fun encodeReminderSnapshot(snapshot: ReminderSnapshot): String {
        val reminders = JSONObject()
        for ((p, r) in snapshot.reminders) reminders.put(p, JSONObject().put("minutes", r.minutes).put("reminderSound", r.reminderSound))
        return JSONObject().put("days", encodeDays(snapshot.days)).put("reminders", reminders).put("locale", snapshot.localeCode).toString()
    }

    fun encodeArmed(armed: Map<String, ArmedEntry>): String {
        val obj = JSONObject()
        for ((k, e) in armed) obj.put(k, JSONObject().put("triggerAt", e.triggerAt).put("armedAt", e.armedAt))
        return obj.toString()
    }

    fun decodeArmed(json: String?): Map<String, ArmedEntry> = decodeEntries(json) { e ->
        ArmedEntry(e.getLong("triggerAt"), e.getLong("armedAt"))
    }

    fun encodeRecords(records: Map<String, Record>): String {
        val obj = JSONObject()
        for ((k, r) in records) obj.put(k, JSONObject().put("outcome", r.outcome.name).put("triggerAt", r.triggerAt).put("lateMinutes", r.lateMinutes))
        return obj.toString()
    }

    fun decodeRecords(json: String?): Map<String, Record> = decodeEntries(json) { e ->
        Record(Outcome.valueOf(e.getString("outcome")), e.getLong("triggerAt"), e.optInt("lateMinutes"))
    }

    fun encodeSlots(slots: List<Slot>): String {
        val arr = JSONArray()
        for (s in slots) arr.put(JSONObject().put("requestCode", s.requestCode).put("key", s.key).put("triggerAt", s.triggerAt))
        return arr.toString()
    }

    fun decodeSlots(json: String?): List<Slot> {
        if (json == null) return emptyList()
        return try {
            val arr = JSONArray(json)
            (0 until arr.length()).mapNotNull { i ->
                val o = arr.optJSONObject(i) ?: return@mapNotNull null
                try {
                    Slot(o.getInt("requestCode"), o.getString("key"), o.getLong("triggerAt"))
                } catch (e: Exception) {
                    null
                }
            }
        } catch (e: Exception) {
            emptyList()
        }
    }

    private fun <T> decodeEntries(json: String?, read: (JSONObject) -> T): Map<String, T> {
        if (json == null) return emptyMap()
        return try {
            val obj = JSONObject(json)
            obj.keys().asSequence().mapNotNull { k ->
                try {
                    k to read(obj.getJSONObject(k))
                } catch (e: Exception) {
                    null
                }
            }.toMap()
        } catch (e: Exception) {
            emptyMap()
        }
    }

    private fun parseDays(arr: JSONArray) = (0 until arr.length()).mapNotNull { i ->
        val d = arr.optJSONObject(i) ?: return@mapNotNull null
        val date = d.optString("date", "").ifEmpty { return@mapNotNull null }
        val t = d.optJSONObject("timings") ?: JSONObject()
        Day(date, t.keys().asSequence().associateWith { t.optString(it, "") })
    }

    private fun encodeDays(days: List<Day>): JSONArray {
        val arr = JSONArray()
        for (d in days) {
            val t = JSONObject()
            for ((k, v) in d.timings) t.put(k, v)
            arr.put(JSONObject().put("date", d.date).put("timings", t))
        }
        return arr
    }
}
