package com.quran.techcsl

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.quran.techcsl/system"

    // Remembered so the adhan silence can be undone exactly.
    private var previousInterruptionFilter: Int? = null
    private var previousRingerMode: Int? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isIgnoringBatteryOptimizations" ->
                    result.success(isIgnoringBatteryOptimizations())
                "requestIgnoreBatteryOptimizations" ->
                    result.success(requestIgnoreBatteryOptimizations())
                "openAppSettings" -> result.success(openAppSettings())
                "openNotificationSettings" -> result.success(openNotificationSettings())
                "openAutoStartSettings" -> result.success(openAutoStartSettings())
                "isDndAccessGranted" -> result.success(isDndAccessGranted())
                "openDndAccessSettings" -> result.success(openDndAccessSettings())
                "enableAdhanDnd" -> result.success(enableAdhanDnd())
                "disableAdhanDnd" -> result.success(disableAdhanDnd())
                "securityReport" -> runSecurityReport(result)
                "refreshNextPrayerWidget" -> {
                    NextPrayerWidgetProvider.refreshAll(applicationContext)
                    result.success(true)
                }
                "isAppInstalled" -> {
                    val pkg = call.argument<String>("package")
                    result.success(pkg != null && isAppInstalled(pkg))
                }
                "shareTextToApp" -> {
                    val text = call.argument<String>("text")
                    val pkg = call.argument<String>("package")
                    result.success(
                        text != null && pkg != null && shareTextToApp(text, pkg),
                    )
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Runs the tamper checks off the main thread because they read `/proc` and
     * open sockets, then replies on the UI thread.
     */
    private fun runSecurityReport(result: MethodChannel.Result) {
        Thread {
            val report = SecurityGuard.report(applicationContext)
            runOnUiThread { result.success(report) }
        }.start()
    }

    /** Whether [packageName] is installed, so the UI can hide dead shortcuts. */
    private fun isAppInstalled(packageName: String): Boolean {
        return try {
            packageManager.getPackageInfo(packageName, 0)
            true
        } catch (error: PackageManager.NameNotFoundException) {
            false
        }
    }

    /**
     * Shares [text] straight into [packageName]'s own share target, skipping
     * the system chooser. Returns false when that app isn't installed or
     * doesn't accept plain-text shares.
     */
    private fun shareTextToApp(text: String, packageName: String): Boolean {
        val intent =
            Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, text)
                setPackage(packageName)
            }
        return try {
            startActivity(intent)
            true
        } catch (error: android.content.ActivityNotFoundException) {
            false
        }
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        return powerManager.isIgnoringBatteryOptimizations(packageName)
    }

    private fun requestIgnoreBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        if (isIgnoringBatteryOptimizations()) return true
        return try {
            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
            true
        } catch (error: Exception) {
            openAppSettings()
        }
    }

    private fun openAppSettings(): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
            true
        } catch (error: Exception) {
            false
        }
    }

    private fun openNotificationSettings(): Boolean {
        return try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                }
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                }
            }
            startActivity(intent)
            true
        } catch (error: Exception) {
            false
        }
    }

    /**
     * Opens the OEM auto-start screen when one is available, falling back to the
     * standard app settings screen. Many OEM ROMs kill background work unless
     * the app is whitelisted there.
     */
    private fun openAutoStartSettings(): Boolean {
        val candidates = listOf(
            Intent().setClassName(
                "com.miui.securitycenter",
                "com.miui.permcenter.autostart.AutoStartManagementActivity",
            ),
            Intent().setClassName(
                "com.huawei.systemmanager",
                "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            ),
            Intent().setClassName(
                "com.huawei.systemmanager",
                "com.huawei.systemmanager.appcontrol.activity.StartupAppControlActivity",
            ),
            Intent().setClassName(
                "com.coloros.safecenter",
                "com.coloros.safecenter.permission.startup.StartupAppListActivity",
            ),
            Intent().setClassName(
                "com.coloros.safecenter",
                "com.coloros.safecenter.startupapp.StartupAppListActivity",
            ),
            Intent().setClassName(
                "com.oppo.safe",
                "com.oppo.safe.permission.startup.StartupAppListActivity",
            ),
            Intent().setClassName(
                "com.iqoo.secure",
                "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity",
            ),
            Intent().setClassName(
                "com.vivo.permissionmanager",
                "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
            ),
            Intent().setClassName(
                "com.samsung.android.lool",
                "com.samsung.android.sm.ui.battery.BatteryActivity",
            ),
            Intent().setClassName(
                "com.letv.android.letvsafe",
                "com.letv.android.letvsafe.AutobootManageActivity",
            ),
            Intent().setClassName(
                "com.asus.mobilemanager",
                "com.asus.mobilemanager.MainActivity",
            ),
        )
        for (intent in candidates) {
            try {
                startActivity(intent)
                return true
            } catch (error: Exception) {
                // Try the next OEM-specific screen.
            }
        }
        return openAppSettings()
    }

    /** Whether the app may toggle "Do Not Disturb" (needed to silence calls). */
    private fun isDndAccessGranted(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val manager =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return manager.isNotificationPolicyAccessGranted
    }

    private fun openDndAccessSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        return try {
            startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS))
            true
        } catch (error: Exception) {
            openAppSettings()
        }
    }

    /**
     * Silences the device for the duration of the adhan: it turns on "Do Not
     * Disturb" (which also mutes incoming calls) and the silent ringer, after
     * remembering the previous state so it can be restored.
     */
    private fun enableAdhanDnd(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val manager =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (!manager.isNotificationPolicyAccessGranted) return false
        return try {
            if (previousInterruptionFilter == null) {
                previousInterruptionFilter = manager.currentInterruptionFilter
            }
            manager.setInterruptionFilter(
                NotificationManager.INTERRUPTION_FILTER_NONE,
            )
            val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            if (previousRingerMode == null) {
                previousRingerMode = audio.ringerMode
            }
            audio.ringerMode = AudioManager.RINGER_MODE_SILENT
            true
        } catch (error: Exception) {
            false
        }
    }

    /** Restores the interruption filter and ringer saved by [enableAdhanDnd]. */
    private fun disableAdhanDnd(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val manager =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return try {
            val filter = previousInterruptionFilter
            if (filter != null && manager.isNotificationPolicyAccessGranted) {
                manager.setInterruptionFilter(filter)
            }
            previousInterruptionFilter = null
            val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val mode = previousRingerMode
            if (mode != null) audio.ringerMode = mode
            previousRingerMode = null
            true
        } catch (error: Exception) {
            false
        }
    }
}
