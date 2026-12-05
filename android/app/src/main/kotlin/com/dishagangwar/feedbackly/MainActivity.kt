package com.dishagangwar.feedbackly

import android.Manifest
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/** FlutterFragmentActivity is required by local_auth's biometric prompt. */
class MainActivity : FlutterFragmentActivity() {
    private val io = Executors.newSingleThreadExecutor()
    private var pendingPermissionAction: ((Boolean) -> Unit)? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Release builds keep submitter details out of screenshots and the recents preview.
        if (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE == 0) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val store = DownloadsStore(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "feedbackly/media_store")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToDownloads" -> {
                        val sourcePath = call.argument<String>("sourcePath")
                        val fileName = call.argument<String>("fileName")
                        val mimeType = call.argument<String>("mimeType")
                        val directory = call.argument<String>("directory")
                        if (sourcePath == null || fileName == null ||
                            mimeType == null || directory == null
                        ) {
                            result.error("bad_args", "Missing argument", null)
                        } else {
                            withStoragePermission(result) {
                                runInBackground(result) {
                                    store.save(sourcePath, fileName, mimeType, directory)
                                }
                            }
                        }
                    }
                    "delete" -> {
                        val uri = call.argument<String>("uri")
                        if (uri == null) {
                            result.error("bad_args", "Missing uri", null)
                        } else {
                            runInBackground(result) {
                                store.delete(uri)
                                null
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Large videos must not be copied on the UI thread. */
    private fun runInBackground(result: MethodChannel.Result, work: () -> Any?) {
        io.execute {
            val outcome = runCatching(work)
            runOnUiThread {
                outcome.fold(
                    onSuccess = { result.success(it) },
                    onFailure = { result.error("storage_error", it.message, null) },
                )
            }
        }
    }

    /** Only Android 9 and below needs a permission to write to Downloads. */
    private fun withStoragePermission(result: MethodChannel.Result, action: () -> Unit) {
        val permission = Manifest.permission.WRITE_EXTERNAL_STORAGE
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q ||
            checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
        ) {
            action()
            return
        }
        if (pendingPermissionAction != null) {
            result.error("busy", "A permission request is already open", null)
            return
        }
        pendingPermissionAction = { granted ->
            if (granted) action() else result.error("permission_denied", "Storage permission denied", null)
        }
        requestPermissions(arrayOf(permission), STORAGE_REQUEST)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != STORAGE_REQUEST) return
        val action = pendingPermissionAction
        pendingPermissionAction = null
        action?.invoke(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
    }

    override fun onDestroy() {
        io.shutdown()
        super.onDestroy()
    }

    private companion object {
        const val STORAGE_REQUEST = 4201
    }
}
