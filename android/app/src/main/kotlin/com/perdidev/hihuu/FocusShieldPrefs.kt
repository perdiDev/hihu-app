package com.perdidev.hihuu

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Process
import android.provider.Settings
import android.telecom.TelecomManager

object FocusShieldPrefs {
    private const val PREFS_NAME = "hihuu_focus_shield"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_MODE = "mode" // "blacklist" | "whitelist"
    private const val KEY_PACKAGES = "packages"
    private const val KEY_ACTIVE = "active"
    private const val KEY_END_AT_MILLIS = "end_at_millis"
    private const val KEY_TASK_TITLE = "task_title"
    private const val KEY_EMERGENCY_EXIT = "pending_emergency_exit"

    const val MODE_BLACKLIST = "blacklist"
    const val MODE_WHITELIST = "whitelist"

    private val STATIC_EXEMPT_PACKAGES = setOf(
        "com.android.systemui",
        "com.android.phone",
        "com.android.server.telecom",
        "com.android.incallui",
        "com.samsung.android.incallui",
        "com.samsung.android.dialer",
        "com.google.android.dialer",
        "com.android.dialer",
        "com.google.android.permissioncontroller",
        "com.android.permissioncontroller",
        "com.google.android.packageinstaller",
        "com.android.packageinstaller",
        "com.android.emergency",
        "com.google.android.apps.safetyhub",
    )

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun isEnabled(context: Context): Boolean = prefs(context).getBoolean(KEY_ENABLED, false)

    fun getMode(context: Context): String =
        prefs(context).getString(KEY_MODE, MODE_BLACKLIST) ?: MODE_BLACKLIST

    fun getPackages(context: Context): Set<String> =
        prefs(context).getStringSet(KEY_PACKAGES, emptySet())?.toSet() ?: emptySet()

    fun isActive(context: Context): Boolean = prefs(context).getBoolean(KEY_ACTIVE, false)

    fun getEndAtMillis(context: Context): Long = prefs(context).getLong(KEY_END_AT_MILLIS, 0L)

    fun getTaskTitle(context: Context): String? = prefs(context).getString(KEY_TASK_TITLE, null)

    fun isCurrentlyEnforced(context: Context, nowMs: Long = System.currentTimeMillis()): Boolean {
        val p = prefs(context)
        if (!p.getBoolean(KEY_ENABLED, false)) return false
        if (!p.getBoolean(KEY_ACTIVE, false)) return false
        return p.getLong(KEY_END_AT_MILLIS, 0L) > nowMs
    }

    fun saveConfig(context: Context, enabled: Boolean, mode: String, packages: Set<String>) {
        val normalizedMode = if (mode == MODE_WHITELIST) MODE_WHITELIST else MODE_BLACKLIST
        prefs(context).edit()
            .putBoolean(KEY_ENABLED, enabled)
            .putString(KEY_MODE, normalizedMode)
            .putStringSet(KEY_PACKAGES, packages.toSet())
            .apply()
    }

    fun setSessionActive(context: Context, active: Boolean, endAtMillis: Long, taskTitle: String?) {
        prefs(context).edit()
            .putBoolean(KEY_ACTIVE, active)
            .putLong(KEY_END_AT_MILLIS, if (active) endAtMillis else 0L)
            .putString(KEY_TASK_TITLE, if (active) taskTitle else null)
            .apply()
    }

    fun markEmergencyExit(context: Context) {
        prefs(context).edit()
            .putBoolean(KEY_ACTIVE, false)
            .putLong(KEY_END_AT_MILLIS, 0L)
            .putString(KEY_TASK_TITLE, null)
            .putBoolean(KEY_EMERGENCY_EXIT, true)
            .apply()
    }

    fun consumeEmergencyExit(context: Context): Boolean {
        val p = prefs(context)
        val pending = p.getBoolean(KEY_EMERGENCY_EXIT, false)
        if (pending) {
            p.edit().putBoolean(KEY_EMERGENCY_EXIT, false).apply()
        }
        return pending
    }

    fun hasUsageStatsPermission(context: Context): Boolean {
        return try {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName,
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName,
                )
            }
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            false
        }
    }

    fun hasOverlayPermission(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(context)
        } else {
            true
        }
    }

    fun shouldBlockPackage(context: Context, packageName: String): Boolean {
        if (packageName.isBlank()) return false
        if (packageName == context.packageName) return false
        if (packageName in STATIC_EXEMPT_PACKAGES) return false
        if (packageName in resolveDynamicExemptPackages(context)) return false

        val mode = getMode(context)
        val selected = getPackages(context)
        return if (mode == MODE_WHITELIST) {
            packageName !in selected
        } else {
            packageName in selected
        }
    }

    private fun resolveDynamicExemptPackages(context: Context): Set<String> {
        val result = mutableSetOf<String>()

        // Default launcher (so user can return Home / see hihuu widgets & answer calls).
        try {
            val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
            val resolved = context.packageManager.resolveActivity(
                homeIntent,
                PackageManager.MATCH_DEFAULT_ONLY,
            )
            resolved?.activityInfo?.packageName?.let { result.add(it) }
        } catch (_: Exception) {
            // Ignore lookup failures.
        }

        // Default dialer.
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val telecom = context.getSystemService(Context.TELECOM_SERVICE) as? TelecomManager
                telecom?.defaultDialerPackage?.let { result.add(it) }
            }
        } catch (_: Exception) {
            // Ignore lookup failures.
        }

        // Active IME / keyboard.
        try {
            val ime = Settings.Secure.getString(
                context.contentResolver,
                Settings.Secure.DEFAULT_INPUT_METHOD,
            )
            ime?.substringBefore('/')?.takeIf { it.isNotBlank() }?.let { result.add(it) }
        } catch (_: Exception) {
            // Ignore lookup failures.
        }

        return result
    }

    fun getAppLabel(context: Context, packageName: String): String {
        return try {
            val pm = context.packageManager
            val info = pm.getApplicationInfo(packageName, 0)
            pm.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            packageName
        }
    }

    fun getInstalledLaunchableApps(context: Context): List<Map<String, String>> {
        val pm = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val resolveInfos = try {
            pm.queryIntentActivities(intent, 0)
        } catch (_: Exception) {
            emptyList()
        }

        val seen = mutableSetOf<String>()
        val apps = mutableListOf<Map<String, String>>()
        for (ri in resolveInfos) {
            val pkg = ri.activityInfo?.packageName ?: continue
            if (pkg == context.packageName) continue
            if (!seen.add(pkg)) continue
            val label = try {
                ri.loadLabel(pm).toString().trim().ifEmpty { pkg }
            } catch (_: Exception) {
                pkg
            }
            apps.add(
                mapOf(
                    "packageName" to pkg,
                    "appName" to label,
                )
            )
        }

        apps.sortBy { it["appName"]?.lowercase() ?: "" }
        return apps
    }
}
