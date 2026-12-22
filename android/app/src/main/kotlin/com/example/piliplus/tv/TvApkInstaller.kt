package com.example.piliplus.tv

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.widget.Toast
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * In-app APK updater channel (`com.example.piliplus/apk_installer`), extracted
 * from `MainActivity.kt` in `M26.2`.
 */
class TvApkInstaller(private val activity: Activity) {
    private val updatePrefs by lazy {
        activity.getSharedPreferences("apk_update", Context.MODE_PRIVATE)
    }
    private var waitingForInstallPermission = false
    private var returningFromInstaller = false

    fun register(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.example.piliplus/apk_installer",
        ).setMethodCallHandler { call, result ->
            if (call.method != "installApk") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val path = call.argument<String>("path")
            if (path == null) {
                result.error("INVALID_APK", "APK path is missing", null)
                return@setMethodCallHandler
            }

            val apkFile = File(path)
            val updateDirectory = File(activity.cacheDir, "apk_updates").canonicalFile
            if (!apkFile.canonicalPath.startsWith(updateDirectory.path + File.separator) ||
                !apkFile.isFile || !apkFile.name.endsWith(".apk", ignoreCase = true)
            ) {
                result.error("INVALID_APK", "APK path is invalid", null)
                return@setMethodCallHandler
            }

            updatePrefs.edit()
                .putString("path", apkFile.absolutePath)
                .putLong("version_code", currentVersionCode())
                .apply()

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !activity.packageManager.canRequestPackageInstalls()
            ) {
                try {
                    waitingForInstallPermission = true
                    activity.startActivity(
                        Intent(
                            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                            Uri.parse("package:${activity.packageName}"),
                        ),
                    )
                    result.success(null)
                } catch (e: Exception) {
                    waitingForInstallPermission = false
                    clearPendingApk(deleteFile = true)
                    result.error("INSTALL_PERMISSION", e.message, null)
                }
                return@setMethodCallHandler
            }

            try {
                launchApkInstaller(apkFile)
                result.success(null)
            } catch (e: Exception) {
                clearPendingApk(deleteFile = true)
                result.error("INSTALL_FAILED", e.message, null)
            }
        }
    }

    fun onResume() {
        when {
            waitingForInstallPermission -> {
                waitingForInstallPermission = false
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                    activity.packageManager.canRequestPackageInstalls()
                ) {
                    val path = updatePrefs.getString("path", null)
                    val apkFile = path?.let(::File)
                    if (apkFile != null && apkFile.isFile) {
                        try {
                            launchApkInstaller(apkFile)
                        } catch (e: Exception) {
                            clearPendingApk(deleteFile = true)
                            Toast.makeText(
                                activity,
                                "无法打开 APK 安装程序",
                                Toast.LENGTH_LONG,
                            ).show()
                        }
                    } else {
                        clearPendingApk(deleteFile = true)
                    }
                } else {
                    clearPendingApk(deleteFile = true)
                    Toast.makeText(
                        activity,
                        "允许 PiliPlus 安装应用后才能更新",
                        Toast.LENGTH_LONG,
                    ).show()
                }
            }

            returningFromInstaller -> {
                returningFromInstaller = false
                clearPendingApk(deleteFile = true)
            }

            else -> cleanupInstalledApk()
        }
    }

    private fun launchApkInstaller(apkFile: File) {
        val uri = FileProvider.getUriForFile(
            activity,
            "${activity.packageName}.apkprovider",
            apkFile,
        )
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        activity.startActivity(intent)
        returningFromInstaller = true
    }

    @Suppress("DEPRECATION")
    private fun currentVersionCode(): Long =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            activity.packageManager.getPackageInfo(activity.packageName, 0).longVersionCode
        } else {
            activity.packageManager.getPackageInfo(activity.packageName, 0).versionCode.toLong()
        }

    private fun cleanupInstalledApk() {
        val oldVersionCode = updatePrefs.getLong("version_code", -1L)
        if (oldVersionCode >= 0 && currentVersionCode() > oldVersionCode) {
            clearPendingApk(deleteFile = true)
        }
    }

    private fun clearPendingApk(deleteFile: Boolean) {
        if (deleteFile) {
            updatePrefs.getString("path", null)?.let { File(it).delete() }
        }
        updatePrefs.edit().clear().apply()
    }
}
