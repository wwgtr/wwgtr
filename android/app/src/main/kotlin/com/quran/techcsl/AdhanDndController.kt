package com.quran.techcsl

import android.app.NotificationManager
import android.content.Context
import android.media.AudioManager

/**
 * Silences notifications and calls for the duration of the adhan, and
 * restores them afterwards.
 *
 * This used to live purely as instance fields on [MainActivity], which only
 * works while that Activity is alive -- so silencing the phone for a
 * scheduled prayer notification that fires with the app fully closed never
 * actually engaged. The previous state is now kept in its own
 * SharedPreferences file instead, so [AdhanDndReceiver] (which runs with no
 * Activity, and sometimes no Flutter engine, around it) can enable and
 * restore it exactly the same way [MainActivity] does.
 */
object AdhanDndController {
    private const val PREFS_NAME = "adhan_dnd_state"
    private const val KEY_FILTER = "previous_interruption_filter"
    private const val KEY_RINGER = "previous_ringer_mode"

    fun isAccessGranted(context: Context): Boolean {
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return manager.isNotificationPolicyAccessGranted
    }

    fun enable(context: Context): Boolean {
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (!manager.isNotificationPolicyAccessGranted) return false
        return try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (!prefs.contains(KEY_FILTER)) {
                prefs
                    .edit()
                    .putInt(KEY_FILTER, manager.currentInterruptionFilter)
                    .apply()
            }
            manager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_NONE)

            val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            if (!prefs.contains(KEY_RINGER)) {
                prefs.edit().putInt(KEY_RINGER, audio.ringerMode).apply()
            }
            audio.ringerMode = AudioManager.RINGER_MODE_SILENT
            true
        } catch (error: Exception) {
            false
        }
    }

    fun disable(context: Context): Boolean {
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (prefs.contains(KEY_FILTER) && manager.isNotificationPolicyAccessGranted) {
                manager.setInterruptionFilter(prefs.getInt(KEY_FILTER, 0))
            }
            val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            if (prefs.contains(KEY_RINGER)) {
                audio.ringerMode = prefs.getInt(KEY_RINGER, AudioManager.RINGER_MODE_NORMAL)
            }
            prefs.edit().remove(KEY_FILTER).remove(KEY_RINGER).apply()
            true
        } catch (error: Exception) {
            false
        }
    }
}
