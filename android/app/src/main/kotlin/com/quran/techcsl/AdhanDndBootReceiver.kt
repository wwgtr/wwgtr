package com.quran.techcsl

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Raw [android.app.AlarmManager] alarms (unlike flutter_local_notifications'
 * own scheduled notifications, which that plugin already re-arms on boot)
 * are cleared by the OS on every reboot, so [AdhanDndReceiver]'s silence/
 * restore alarms need their own boot receiver to re-arm them.
 */
class AdhanDndBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        AdhanDndReceiver.rearmFromPrefs(context)
    }
}
