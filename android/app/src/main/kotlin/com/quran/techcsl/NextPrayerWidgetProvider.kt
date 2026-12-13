package com.quran.techcsl

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews

/**
 * Shows the next prayer's name and time on the home screen.
 *
 * The data is written by the Flutter app through the legacy, synchronous
 * shared_preferences API -- the one that still persists to the native
 * Android "FlutterSharedPreferences" file this class reads directly. The
 * newer async shared_preferences API uses a different (DataStore) storage
 * backend that isn't readable this way, so the Dart side must keep using
 * the legacy API for these two keys specifically.
 */
class NextPrayerWidgetProvider : AppWidgetProvider() {
    companion object {
        private const val PREFS_NAME = "FlutterSharedPreferences"
        private const val KEY_LABEL = "flutter.widget_next_prayer_label"
        private const val KEY_TIME = "flutter.widget_next_prayer_time"

        /** Called from [MainActivity] right after Dart writes fresh data. */
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, NextPrayerWidgetProvider::class.java),
            )
            if (ids.isNotEmpty()) pushUpdate(context, manager, ids)
        }

        private fun pushUpdate(
            context: Context,
            manager: AppWidgetManager,
            ids: IntArray,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val label = prefs.getString(KEY_LABEL, null) ?: "قرآني"
            val time = prefs.getString(KEY_TIME, null) ?: "--:--"
            val launchIntent =
                context.packageManager.getLaunchIntentForPackage(context.packageName)
            val pendingIntent = launchIntent?.let {
                PendingIntent.getActivity(
                    context,
                    0,
                    it,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
            }

            for (id in ids) {
                val views = RemoteViews(context.packageName, R.layout.next_prayer_widget)
                views.setTextViewText(R.id.widget_prayer_name, label)
                views.setTextViewText(R.id.widget_prayer_time, time)
                if (pendingIntent != null) {
                    views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
                }
                manager.updateAppWidget(id, views)
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        pushUpdate(context, appWidgetManager, appWidgetIds)
    }
}
