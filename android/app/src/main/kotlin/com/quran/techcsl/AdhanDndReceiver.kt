package com.quran.techcsl

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.util.Calendar

/**
 * Fires at each scheduled prayer-notification time to silence the phone via
 * [AdhanDndController], and again afterwards to restore it -- independently
 * of whether [MainActivity] or the Flutter engine is running at all, which a
 * purely in-app silence/restore call never covers.
 *
 * Dart (via [MainActivity]'s "scheduleAdhanDnd") supplies the next
 * occurrence of each enabled prayer's notification time; this receiver then
 * keeps re-arming its own enable or disable alarm one day ahead every time
 * either one fires, so it keeps working even if the app isn't reopened for a
 * while. The next time Dart does reschedule with freshly computed prayer
 * times, [schedule] replaces every slot outright.
 *
 * The enable and disable alarms for a slot are rearmed independently of one
 * another (never both from the same firing): rearming both when only one
 * fires would overwrite the other one's still-pending, same-day alarm with
 * a far-future one, leaving the phone silenced (or a stale silence
 * unrestored) for the rest of the day.
 */
class AdhanDndReceiver : BroadcastReceiver() {
    companion object {
        private const val ACTION_ENABLE = "com.quran.techcsl.action.ADHAN_DND_ENABLE"
        private const val ACTION_DISABLE = "com.quran.techcsl.action.ADHAN_DND_DISABLE"
        private const val EXTRA_SLOT = "slot"

        private const val PREFS_NAME = "adhan_dnd_schedule"
        private const val KEY_COUNT = "count"
        private const val KEY_DURATION = "duration_minutes"
        private fun keyHour(slot: Int) = "slot_${slot}_hour"
        private fun keyMinute(slot: Int) = "slot_${slot}_minute"

        private const val ENABLE_REQUEST_BASE = 4900
        private const val DISABLE_REQUEST_BASE = 4950

        /**
         * Replaces every currently-scheduled slot with [times] (hour/minute
         * pairs, local time), each silencing the phone for
         * [durationMinutes] starting at that time.
         */
        fun schedule(context: Context, times: List<Pair<Int, Int>>, durationMinutes: Int) {
            cancelAll(context)
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val editor = prefs.edit()
            editor.putInt(KEY_COUNT, times.size)
            editor.putInt(KEY_DURATION, durationMinutes)
            for ((slot, time) in times.withIndex()) {
                editor.putInt(keyHour(slot), time.first)
                editor.putInt(keyMinute(slot), time.second)
            }
            editor.apply()

            for (slot in times.indices) {
                armEnable(context, slot)
                armDisable(context, slot)
            }
        }

        /** Cancels every slot and forgets the stored schedule. */
        fun cancelAll(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val count = prefs.getInt(KEY_COUNT, 0)
            val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            for (slot in 0 until count) {
                cancelPending(context, manager, ACTION_ENABLE, ENABLE_REQUEST_BASE + slot)
                cancelPending(context, manager, ACTION_DISABLE, DISABLE_REQUEST_BASE + slot)
            }
            prefs.edit().clear().apply()
        }

        /** Re-arms every previously stored slot; called after a reboot. */
        fun rearmFromPrefs(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val count = prefs.getInt(KEY_COUNT, 0)
            for (slot in 0 until count) {
                armEnable(context, slot)
                armDisable(context, slot)
            }
        }

        private fun armEnable(context: Context, slot: Int) {
            val hourMinute = readHourMinute(context, slot) ?: return
            val atMillis = nextOccurrence(hourMinute.first, hourMinute.second)
            armExact(
                context,
                ACTION_ENABLE,
                ENABLE_REQUEST_BASE + slot,
                slot,
                atMillis,
            )
        }

        private fun armDisable(context: Context, slot: Int) {
            val hourMinute = readHourMinute(context, slot) ?: return
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val durationMinutes = prefs.getInt(KEY_DURATION, 3)
            val enableAt = nextOccurrence(hourMinute.first, hourMinute.second)
            val atMillis = Calendar.getInstance().apply {
                timeInMillis = enableAt
                add(Calendar.MINUTE, durationMinutes)
            }.timeInMillis
            armExact(
                context,
                ACTION_DISABLE,
                DISABLE_REQUEST_BASE + slot,
                slot,
                atMillis,
            )
        }

        private fun readHourMinute(context: Context, slot: Int): Pair<Int, Int>? {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (!prefs.contains(keyHour(slot))) return null
            return Pair(prefs.getInt(keyHour(slot), 0), prefs.getInt(keyMinute(slot), 0))
        }

        private fun nextOccurrence(hour: Int, minute: Int): Long {
            val now = Calendar.getInstance()
            val next = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            if (!next.after(now)) next.add(Calendar.DAY_OF_MONTH, 1)
            return next.timeInMillis
        }

        private fun armExact(
            context: Context,
            action: String,
            requestCode: Int,
            slot: Int,
            atMillis: Long,
        ) {
            val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, AdhanDndReceiver::class.java).apply {
                this.action = action
                putExtra(EXTRA_SLOT, slot)
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            try {
                manager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    atMillis,
                    pendingIntent,
                )
            } catch (error: SecurityException) {
                // Exact-alarm permission was revoked after scheduling; skip
                // silently rather than crash a broadcast receiver.
            }
        }

        private fun cancelPending(
            context: Context,
            manager: AlarmManager,
            action: String,
            requestCode: Int,
        ) {
            val intent = Intent(context, AdhanDndReceiver::class.java).apply {
                this.action = action
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (pendingIntent != null) {
                manager.cancel(pendingIntent)
                pendingIntent.cancel()
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val slot = intent.getIntExtra(EXTRA_SLOT, -1)
        if (slot < 0) return
        when (intent.action) {
            ACTION_ENABLE -> {
                AdhanDndController.enable(context)
                armEnable(context, slot)
            }
            ACTION_DISABLE -> {
                AdhanDndController.disable(context)
                armDisable(context, slot)
            }
        }
    }
}
