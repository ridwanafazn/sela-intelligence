package com.ridwanafazn.sela

import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Journal text must not show in the recent-apps list. Screenshots the
        // user takes on purpose still work. Android 13 and newer only.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // In-app updates: the app downloads a release APK itself and hands it
        // to the system installer, which asks the user to confirm.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sela/updates")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "info" -> {
                        val info = packageManager.getPackageInfo(packageName, 0)
                        val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            info.longVersionCode
                        } else {
                            @Suppress("DEPRECATION") info.versionCode.toLong()
                        }
                        result.success(
                            mapOf(
                                "packageName" to packageName,
                                "versionName" to info.versionName,
                                "versionCode" to code,
                            )
                        )
                    }
                    "download" -> {
                        startDownload(
                            call.argument<String>("url")!!,
                            call.argument<String>("version")!!,
                            call.argument<String>("sha256"),
                            call.argument<Number>("size")?.toLong(),
                        )
                        result.success(null)
                    }
                    "status" -> result.success(downloadStatus())
                    "cancel" -> {
                        cancelDownload()
                        result.success(null)
                    }
                    "canInstall" -> result.success(
                        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                            packageManager.canRequestPackageInstalls()
                    )
                    "openInstallSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startActivity(
                                Intent(
                                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                    Uri.parse("package:$packageName"),
                                )
                            )
                        }
                        result.success(null)
                    }
                    "install" -> {
                        val path = call.argument<String>("path")
                        val file = path?.let(::File)
                        if (file == null || !file.exists()) {
                            result.error("missing", "APK not found", null)
                        } else {
                            val uri = FileProvider.getUriForFile(
                                this,
                                "$packageName.fileprovider",
                                file,
                            )
                            startActivity(
                                Intent(Intent.ACTION_VIEW)
                                    .setDataAndType(uri, "application/vnd.android.package-archive")
                                    .addFlags(
                                        Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                            Intent.FLAG_ACTIVITY_NEW_TASK
                                    )
                            )
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // The system DownloadManager does the download, so it keeps going when
    // SELA is in the background or closed, shows its progress in the
    // notification shade, and resumes after a dropped connection. The current
    // download is remembered here so the app can pick it up again.
    private val updates get() = getSharedPreferences("sela_updates", Context.MODE_PRIVATE)
    private val downloads get() = getSystemService(DownloadManager::class.java)
    private val updatesDir get() = File(getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS), "updates")

    private fun startDownload(url: String, version: String, sha256: String?, size: Long?) {
        cancelDownload()
        val name = "SELA-$version.apk"
        val request = DownloadManager.Request(Uri.parse(url))
            .setTitle("SELA $version")
            .setDescription("Pembaruan SELA")
            .setMimeType("application/vnd.android.package-archive")
            .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
            .setDestinationInExternalFilesDir(this, Environment.DIRECTORY_DOWNLOADS, "updates/$name")
        val id = downloads.enqueue(request)
        updates.edit()
            .putLong("id", id)
            .putString("version", version)
            .putString("sha256", sha256)
            .putLong("size", size ?: -1)
            .putString("path", File(updatesDir, name).absolutePath)
            .apply()
    }

    private fun cancelDownload() {
        val id = updates.getLong("id", -1)
        if (id >= 0) downloads.remove(id)
        updates.edit().clear().apply()
        updatesDir.listFiles()?.forEach { it.delete() }
    }

    private fun downloadStatus(): Map<String, Any?>? {
        val id = updates.getLong("id", -1)
        if (id < 0) return null
        var status = "missing"
        var done = 0L
        var total = -1L
        downloads.query(DownloadManager.Query().setFilterById(id))?.use { cursor ->
            if (cursor.moveToFirst()) {
                status = when (cursor.getInt(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))) {
                    DownloadManager.STATUS_SUCCESSFUL -> "success"
                    DownloadManager.STATUS_FAILED -> "failed"
                    DownloadManager.STATUS_PAUSED -> "paused"
                    DownloadManager.STATUS_PENDING -> "pending"
                    else -> "running"
                }
                done = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
                total = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
            }
        }
        return mapOf(
            "version" to updates.getString("version", null),
            "sha256" to updates.getString("sha256", null),
            "size" to updates.getLong("size", -1),
            "path" to updates.getString("path", null),
            "status" to status,
            "done" to done,
            "total" to total,
        )
    }
}
