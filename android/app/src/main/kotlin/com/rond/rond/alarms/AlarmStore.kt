package com.rond.rond.alarms

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

data class AlarmRecord(
    val id: Int,
    val shiftId: String,
    val triggerAtMillis: Long,
    val title: String,
    val body: String,
)

object AlarmStore {
    private const val PREFS_NAME = "rond_native_alarms"
    private const val KEY_ALARMS = "scheduled_alarms_v1"
    private const val KEY_AUTOSTART_CONFIRMED = "autostart_confirmed_v1"
    private const val KEY_SNOOZE_MINUTES = "snooze_minutes_v1"
    private const val KEY_RINGTONE_KEY = "ringtone_key_v1"
    private const val KEY_RINGTONE_URI = "ringtone_uri_v1"
    private const val GRACE_MILLIS = 60_000L

    fun getSnoozeMinutes(context: Context): Int {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getInt(KEY_SNOOZE_MINUTES, 5)
    }

    fun setSnoozeMinutes(context: Context, minutes: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putInt(KEY_SNOOZE_MINUTES, minutes).apply()
    }

    fun getRingtoneKey(context: Context): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getString(KEY_RINGTONE_KEY, "beacon") ?: "beacon"
    }

    fun getRingtoneUri(context: Context): String? {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getString(KEY_RINGTONE_URI, null)
    }

    fun setRingtone(context: Context, key: String, uri: String?) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .putString(KEY_RINGTONE_KEY, key)
            .putString(KEY_RINGTONE_URI, uri)
            .apply()
    }

    fun isAutostartConfirmed(context: Context): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getBoolean(KEY_AUTOSTART_CONFIRMED, false)
    }

    fun setAutostartConfirmed(context: Context, confirmed: Boolean) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putBoolean(KEY_AUTOSTART_CONFIRMED, confirmed).apply()
    }

    fun load(context: Context): List<AlarmRecord> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_ALARMS, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            val result = ArrayList<AlarmRecord>(array.length())
            for (i in 0 until array.length()) {
                val obj = array.optJSONObject(i) ?: continue
                val id = obj.optInt("id", 0)
                val triggerAtMillis = obj.optLong("triggerAtMillis", 0L)
                val title = obj.optString("title", "")
                if (id == 0 || triggerAtMillis <= 0L || title.isEmpty()) continue
                result.add(
                    AlarmRecord(
                        id = id,
                        shiftId = obj.optString("shiftId", ""),
                        triggerAtMillis = triggerAtMillis,
                        title = title,
                        body = obj.optString("body", ""),
                    ),
                )
            }
            result
        } catch (_: Throwable) {
            emptyList()
        }
    }

    fun save(context: Context, records: List<AlarmRecord>) {
        val array = JSONArray()
        for (item in records) {
            array.put(
                JSONObject().apply {
                    put("id", item.id)
                    put("shiftId", item.shiftId)
                    put("triggerAtMillis", item.triggerAtMillis)
                    put("title", item.title)
                    put("body", item.body)
                },
            )
        }
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putString(KEY_ALARMS, array.toString()).commit()
    }

    fun upsertAll(context: Context, incoming: List<AlarmRecord>, nowMillis: Long): List<AlarmRecord> {
        val byId = LinkedHashMap<Int, AlarmRecord>()
        for (existing in load(context)) {
            if (existing.triggerAtMillis > nowMillis - GRACE_MILLIS) {
                byId[existing.id] = existing
            }
        }
        for (item in incoming) {
            if (item.triggerAtMillis > nowMillis - GRACE_MILLIS) {
                byId[item.id] = item
            }
        }
        val merged = byId.values.toList()
        save(context, merged)
        return merged
    }

    fun removeById(context: Context, id: Int) {
        val remaining = load(context).filterNot { it.id == id }
        save(context, remaining)
    }

    fun clear(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().remove(KEY_ALARMS).commit()
    }
}
