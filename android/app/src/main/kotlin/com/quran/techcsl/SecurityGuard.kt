package com.quran.techcsl

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Debug
import java.io.File
import java.net.InetSocketAddress
import java.net.Socket
import java.security.MessageDigest

/**
 * Runtime tamper detection.
 *
 * This is a defence-in-depth deterrent for the owner's own build: it verifies
 * the APK was signed with the expected certificate (so a repackaged and
 * re-signed build, for example one produced by reflutter, is rejected) and it
 * looks for common instrumentation tooling (Frida) and root/debugger/emulator
 * environments.
 *
 * No client-side check is unbreakable; it raises the cost of casual tampering.
 */
object SecurityGuard {

    /** SHA-256 of the release signing certificate this build expects. */
    private const val EXPECTED_SIGNATURE_SHA256 =
        "df1c16f12dd2427bf392a5048fb004173b986c755b31e9e3e7cce8300d32c0d8"

    private val FRIDA_LIBRARY_MARKERS = listOf(
        "frida",
        "gadget",
        "linjector",
        "gum-js-loop",
        "frida-agent",
        "frida-gadget",
    )

    private val FRIDA_PORTS = intArrayOf(27042, 27043)

    private val FRIDA_FILES = listOf(
        "/data/local/tmp/frida-server",
        "/data/local/tmp/re.frida.server",
        "/data/local/tmp/frida",
        "/data/local/tmp/frida-server-16",
        "/sdcard/frida-server",
    )

    private val SU_PATHS = listOf(
        "/system/app/Superuser.apk",
        "/sbin/su",
        "/system/bin/su",
        "/system/xbin/su",
        "/data/local/xbin/su",
        "/data/local/bin/su",
        "/system/sd/xbin/su",
        "/system/bin/failsafe/su",
        "/data/local/su",
        "/su/bin/su",
        "/magisk/.core/bin/su",
    )

    private val MAGISK_PATHS = listOf(
        "/sbin/.magisk",
        "/dev/.magisk.unblock",
        "/data/adb/magisk",
        "/data/adb/modules",
    )

    /** Runs every check and returns a plain map for the Dart side. */
    fun report(context: Context): Map<String, Any> = mapOf(
        "signatureValid" to verifySignature(context),
        "frida" to isFridaDetected(),
        "rooted" to isRooted(),
        "debugger" to isDebuggerConnected(),
        "emulator" to isEmulator(),
    )

    /** Whether the installed APK carries the certificate this build shipped with. */
    private fun verifySignature(context: Context): Boolean {
        return try {
            val packageManager = context.packageManager
            val packageName = context.packageName
            val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val info = packageManager.getPackageInfo(
                    packageName,
                    PackageManager.GET_SIGNING_CERTIFICATES,
                )
                info.signingInfo?.apkContentsSigners
            } else {
                @Suppress("DEPRECATION")
                val info = packageManager.getPackageInfo(
                    packageName,
                    PackageManager.GET_SIGNATURES,
                )
                @Suppress("DEPRECATION")
                info.signatures
            }
            val certificate = signatures?.firstOrNull() ?: return false
            val digest = MessageDigest.getInstance("SHA-256")
                .digest(certificate.toByteArray())
            val hex = digest.joinToString("") { "%02x".format(it) }
            hex.equals(EXPECTED_SIGNATURE_SHA256, ignoreCase = true)
        } catch (error: Exception) {
            false
        }
    }

    private fun isFridaDetected(): Boolean {
        // 1. Frida libraries mapped into this process.
        try {
            val maps = File("/proc/self/maps")
            if (maps.exists()) {
                val mapped = maps.readLines().any { line ->
                    val lower = line.lowercase()
                    FRIDA_LIBRARY_MARKERS.any { lower.contains(it) }
                }
                if (mapped) return true
            }
        } catch (_: Exception) {
        }

        // 2. Frida's well-known ports listening on localhost.
        for (port in FRIDA_PORTS) {
            if (isPortOpen(port)) return true
        }

        // 3. Frida binaries commonly dropped on the device.
        if (FRIDA_FILES.any { File(it).exists() }) return true

        // 4. Threads spawned by the Frida agent.
        try {
            val threads = File("/proc/self/task").listFiles().orEmpty()
            val agentThread = threads.any { task ->
                val comm = File(task, "comm")
                if (!comm.exists()) {
                    false
                } else {
                    val name = comm.readText().trim().lowercase()
                    name.contains("frida") || name.contains("gum-js-loop")
                }
            }
            if (agentThread) return true
        } catch (_: Exception) {
        }

        return false
    }

    private fun isPortOpen(port: Int): Boolean {
        return try {
            Socket().use { socket ->
                socket.connect(InetSocketAddress("127.0.0.1", port), 200)
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun isRooted(): Boolean {
        if (SU_PATHS.any { File(it).exists() }) return true
        if (MAGISK_PATHS.any { File(it).exists() }) return true
        if (Build.TAGS?.contains("test-keys") == true) return true
        return try {
            val process = Runtime.getRuntime().exec(arrayOf("which", "su"))
            process.inputStream.read() != -1
        } catch (_: Exception) {
            false
        }
    }

    private fun isDebuggerConnected(): Boolean {
        if (Debug.isDebuggerConnected() || Debug.waitingForDebugger()) return true
        return try {
            File("/proc/self/status").readLines().any { line ->
                line.startsWith("TracerPid:") &&
                    line.substringAfter(':').trim() != "0"
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun isEmulator(): Boolean {
        val fingerprint = Build.FINGERPRINT.lowercase()
        val model = Build.MODEL.lowercase()
        val hardware = Build.HARDWARE.lowercase()
        val product = Build.PRODUCT.lowercase()
        return fingerprint.contains("generic") ||
            fingerprint.contains("vbox") ||
            fingerprint.contains("emulator") ||
            model.contains("google_sdk") ||
            model.contains("emulator") ||
            model.contains("android sdk") ||
            hardware.contains("goldfish") ||
            hardware.contains("ranchu") ||
            product.contains("sdk")
    }
}
