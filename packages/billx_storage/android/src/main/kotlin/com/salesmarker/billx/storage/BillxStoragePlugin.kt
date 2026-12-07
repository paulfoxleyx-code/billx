package com.salesmarker.billx.storage

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Flutter plugin persisting BillX Excel backups via MediaStore.Files (API 29+)
 * or legacy public Documents/BillX/ (API 24-28) using ONLY applicationContext.
 *
 * Registered via [FlutterPlugin] so background WorkManager engines can invoke
 * save, listOwned, and deleteOwned even when the app Activity is detached or
 * swiped away. [ActivityAware] is used strictly for optional foreground runtime
 * permission prompts on Android 9 and lower.
 */
class BillxStoragePlugin :
    FlutterPlugin,
    MethodCallHandler,
    ActivityAware,
    PluginRegistry.RequestPermissionsResultListener {

    private var channel: MethodChannel? = null
    private lateinit var applicationContext: Context
    private var activity: Activity? = null
    private var activityBinding: ActivityPluginBinding? = null
    private var pendingPermissionResult: Result? = null

    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor: ExecutorService = Executors.newSingleThreadExecutor()

    companion object {
        private const val CHANNEL_NAME = "com.salesmarker.in/billx_storage"
        private const val REQ_CODE_WRITE_STORAGE = 4819
        private const val DEFAULT_XLSX_MIME =
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL_NAME).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        ioExecutor.shutdown()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivity() {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
        activity = null
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQ_CODE_WRITE_STORAGE) return false
        val pending = pendingPermissionResult ?: return false
        pendingPermissionResult = null
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        pending.success(granted)
        return true
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "getAndroidSdkInt" -> result.success(Build.VERSION.SDK_INT)

            "hasLegacyWritePermission" -> result.success(checkLegacyWritePermission())

            "requestLegacyWritePermission" -> {
                if (checkLegacyWritePermission()) {
                    result.success(true)
                    return
                }
                val currentActivity = activity
                if (currentActivity == null) {
                    // Background engine has no Activity; never crash.
                    result.success(false)
                    return
                }
                if (pendingPermissionResult != null) {
                    result.error(
                        "PERMISSION_IN_PROGRESS",
                        "A storage permission request is already active.",
                        null,
                    )
                    return
                }
                pendingPermissionResult = result
                ActivityCompat.requestPermissions(
                    currentActivity,
                    arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE),
                    REQ_CODE_WRITE_STORAGE,
                )
            }

            "saveAutoBackup" -> {
                val fileName = call.argument<String>("fileName")
                val bytes = call.argument<ByteArray>("bytes")
                val relativeDir = call.argument<String>("relativeDir") ?: "Documents/BillX"
                val mimeType = call.argument<String>("mimeType") ?: DEFAULT_XLSX_MIME
                if (fileName.isNullOrBlank() || bytes == null) {
                    result.error("INVALID_ARGS", "fileName and bytes are required.", null)
                    return
                }
                runAsync(result) {
                    saveAutoBackupInternal(
                        fileName = fileName,
                        bytes = bytes,
                        relativeDir = relativeDir,
                        mimeType = mimeType,
                    )
                }
            }

            "listOwnedBackups" -> {
                val relativeDir = call.argument<String>("relativeDir") ?: "Documents/BillX"
                runAsync(result) {
                    listOwnedBackupsInternal(relativeDir)
                }
            }

            "deleteOwnedBackup" -> {
                val id = call.argument<String>("id")
                if (id.isNullOrBlank()) {
                    result.error("INVALID_ARGS", "id is required.", null)
                    return
                }
                runAsync(result) {
                    deleteOwnedBackupInternal(id)
                }
            }

            else -> result.notImplemented()
        }
    }

    private fun runAsync(result: Result, block: () -> Any?) {
        ioExecutor.execute {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (sec: SecurityException) {
                mainHandler.post {
                    result.error("PERMISSION_DENIED", sec.message ?: "Storage access denied.", null)
                }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("STORAGE_ERROR", e.message ?: "Storage operation failed.", null)
                }
            }
        }
    }

    private fun checkLegacyWritePermission(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) return true
        return ContextCompat.checkSelfPermission(
            applicationContext,
            Manifest.permission.WRITE_EXTERNAL_STORAGE,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun normalizeRelativeDir(raw: String): String {
        val trimmed = raw.trim().trim('/')
        val base = if (trimmed.isEmpty()) "Documents/BillX" else trimmed
        return "$base/"
    }

    private fun saveAutoBackupInternal(
        fileName: String,
        bytes: ByteArray,
        relativeDir: String,
        mimeType: String,
    ): Map<String, Any> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            return saveMediaStoreQPlus(
                fileName = fileName,
                bytes = bytes,
                relativeDir = normalizeRelativeDir(relativeDir),
                mimeType = mimeType,
            )
        }
        return saveLegacyPublicDocs(
            fileName = fileName,
            bytes = bytes,
            subFolder = relativeDir.trim('/').substringAfter('/', "BillX"),
        )
    }

    private fun saveMediaStoreQPlus(
        fileName: String,
        bytes: ByteArray,
        relativeDir: String,
        mimeType: String,
    ): Map<String, Any> {
        val resolver = applicationContext.contentResolver
        val collection = MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val tempName = "billx_tmp_${System.nanoTime()}.xlsx"

        val pendingValues = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, tempName)
            put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
            put(MediaStore.MediaColumns.RELATIVE_PATH, relativeDir)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }

        val pendingUri = resolver.insert(collection, pendingValues)
            ?: throw IllegalStateException("MediaStore failed to create entry in $relativeDir.")

        try {
            resolver.openOutputStream(pendingUri, "w")?.use { out ->
                out.write(bytes)
                out.flush()
            } ?: throw IllegalStateException("Unable to open MediaStore output stream.")

            // Replace any previously owned file with the exact same name first so
            // second auto-saves on the same day keep the clean canonical file name.
            deleteExistingOwnedByNameQPlus(relativeDir, fileName)

            val publishValues = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.IS_PENDING, 0)
            }
            val updated = resolver.update(pendingUri, publishValues, null, null)
            var finalName = fileName
            if (updated <= 0) {
                // If an unowned legacy file from a previous uninstall blocks the
                // exact display name, clear IS_PENDING with a unique suffix rather
                // than losing the backup.
                finalName = "${fileName.removeSuffix(".xlsx")}_${System.currentTimeMillis()}.xlsx"
                val fallbackValues = ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, finalName)
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                }
                resolver.update(pendingUri, fallbackValues, null, null)
            }

            val nowMillis = System.currentTimeMillis()
            return mapOf(
                "id" to pendingUri.toString(),
                "name" to finalName,
                "modifiedAtMillis" to nowMillis,
                "sizeBytes" to bytes.size,
                "locationLabel" to relativeDir.trimEnd('/'),
            )
        } catch (e: Exception) {
            try {
                resolver.delete(pendingUri, null, null)
            } catch (_: Exception) {
            }
            throw e
        }
    }

    private fun deleteExistingOwnedByNameQPlus(relativeDir: String, fileName: String) {
        val resolver = applicationContext.contentResolver
        val collection = MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val projection = arrayOf(
            MediaStore.MediaColumns._ID,
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.MediaColumns.OWNER_PACKAGE_NAME,
        )
        val selection = "${MediaStore.MediaColumns.IS_PENDING} = 0 AND " +
            "${MediaStore.MediaColumns.RELATIVE_PATH} LIKE ? AND " +
            "${MediaStore.MediaColumns.DISPLAY_NAME} = ?"
        val args = arrayOf("${relativeDir.trimEnd('/')}%", fileName)
        val toDelete = mutableListOf<Uri>()

        resolver.query(collection, projection, selection, args, null)?.use { cursor ->
            val idIdx = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
            val ownerIdx = cursor.getColumnIndex(MediaStore.MediaColumns.OWNER_PACKAGE_NAME)
            while (cursor.moveToNext()) {
                val owner = if (ownerIdx >= 0) cursor.getString(ownerIdx) else null
                if (owner != null && owner != applicationContext.packageName) continue
                val rowId = cursor.getLong(idIdx)
                toDelete.add(ContentUris.withAppendedId(collection, rowId))
            }
        }
        for (uri in toDelete) {
            try {
                resolver.delete(uri, null, null)
            } catch (_: SecurityException) {
            }
        }
    }

    private fun listOwnedBackupsInternal(relativeDir: String): List<Map<String, Any>> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val collection = MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            val cleanPrefix = "${relativeDir.trim().trim('/')}/"
            val projection = arrayOf(
                MediaStore.MediaColumns._ID,
                MediaStore.MediaColumns.DISPLAY_NAME,
                MediaStore.MediaColumns.DATE_MODIFIED,
                MediaStore.MediaColumns.DATE_ADDED,
                MediaStore.MediaColumns.SIZE,
                MediaStore.MediaColumns.OWNER_PACKAGE_NAME,
            )
            val selection = "${MediaStore.MediaColumns.IS_PENDING} = 0 AND " +
                "${MediaStore.MediaColumns.RELATIVE_PATH} LIKE ?"
            val args = arrayOf("$cleanPrefix%")
            val sortOrder = "${MediaStore.MediaColumns.DATE_MODIFIED} DESC"
            val results = mutableListOf<Map<String, Any>>()

            resolver.query(collection, projection, selection, args, sortOrder)?.use { cursor ->
                val idIdx = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
                val nameIdx = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.DISPLAY_NAME)
                val modIdx = cursor.getColumnIndex(MediaStore.MediaColumns.DATE_MODIFIED)
                val addedIdx = cursor.getColumnIndex(MediaStore.MediaColumns.DATE_ADDED)
                val sizeIdx = cursor.getColumnIndex(MediaStore.MediaColumns.SIZE)
                val ownerIdx = cursor.getColumnIndex(MediaStore.MediaColumns.OWNER_PACKAGE_NAME)

                while (cursor.moveToNext()) {
                    val owner = if (ownerIdx >= 0) cursor.getString(ownerIdx) else null
                    if (owner != null && owner != applicationContext.packageName) continue
                    val name = cursor.getString(nameIdx) ?: continue
                    if (!name.startsWith("BillX_Backup_") || !name.endsWith(".xlsx")) continue
                    val id = cursor.getLong(idIdx)
                    val uri = ContentUris.withAppendedId(collection, id)
                    val modSec = if (modIdx >= 0) cursor.getLong(modIdx) else 0L
                    val addedSec = if (addedIdx >= 0) cursor.getLong(addedIdx) else 0L
                    val effectiveSec = if (modSec > 0L) modSec else addedSec
                    val size = if (sizeIdx >= 0) cursor.getLong(sizeIdx) else 0L

                    results.add(
                        mapOf(
                            "id" to uri.toString(),
                            "name" to name,
                            "modifiedAtMillis" to (effectiveSec * 1000L),
                            "sizeBytes" to size,
                            "locationLabel" to cleanPrefix.trimEnd('/'),
                        ),
                    )
                }
            }
            return results
        }

        if (!checkLegacyWritePermission()) return emptyList()
        val dir = legacyBillxDirectory(relativeDir.trim('/').substringAfter('/', "BillX"))
        if (!dir.exists() || !dir.isDirectory) return emptyList()
        val files = dir.listFiles { file ->
            file.isFile &&
                file.name.startsWith("BillX_Backup_") &&
                file.name.endsWith(".xlsx")
        } ?: emptyArray()
        return files
            .sortedByDescending { it.lastModified() }
            .map { file ->
                mapOf(
                    "id" to file.absolutePath,
                    "name" to file.name,
                    "modifiedAtMillis" to file.lastModified(),
                    "sizeBytes" to file.length(),
                    "locationLabel" to "Documents/${dir.name}",
                )
            }
    }

    private fun deleteOwnedBackupInternal(id: String): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            if (!id.startsWith("content://")) return false
            val uri = Uri.parse(id)
            return try {
                applicationContext.contentResolver.delete(uri, null, null) > 0
            } catch (_: SecurityException) {
                false
            }
        }
        if (!checkLegacyWritePermission()) return false
        val billxDir = legacyBillxDirectory("BillX").canonicalFile
        val target = File(id).canonicalFile
        if (target.parentFile != billxDir) return false
        return target.exists() && target.delete()
    }

    @Suppress("DEPRECATION")
    private fun legacyBillxDirectory(subFolder: String): File {
        val docsRoot =
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS)
        return File(docsRoot, subFolder.ifBlank { "BillX" })
    }

    private fun saveLegacyPublicDocs(
        fileName: String,
        bytes: ByteArray,
        subFolder: String,
    ): Map<String, Any> {
        if (!checkLegacyWritePermission()) {
            throw SecurityException(
                "WRITE_EXTERNAL_STORAGE permission is required on Android 9 and lower.",
            )
        }
        val billxDir = legacyBillxDirectory(subFolder)
        if (!billxDir.exists() && !billxDir.mkdirs()) {
            throw IllegalStateException(
                "Could not create directory ${billxDir.absolutePath}.",
            )
        }
        val tempFile = File(billxDir, ".tmp_${System.nanoTime()}_$fileName")
        val targetFile = File(billxDir, fileName)
        FileOutputStream(tempFile).use { out ->
            out.write(bytes)
            out.flush()
            out.fd.sync()
        }
        if (targetFile.exists()) {
            targetFile.delete()
        }
        if (!tempFile.renameTo(targetFile)) {
            tempFile.copyTo(targetFile, overwrite = true)
            tempFile.delete()
        }
        return mapOf(
            "id" to targetFile.absolutePath,
            "name" to fileName,
            "modifiedAtMillis" to targetFile.lastModified(),
            "sizeBytes" to bytes.size,
            "locationLabel" to "Documents/$subFolder",
        )
    }
}
