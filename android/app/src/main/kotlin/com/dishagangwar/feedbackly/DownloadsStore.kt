package com.dishagangwar.feedbackly

import android.content.ContentValues
import android.content.Context
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.annotation.RequiresApi
import java.io.File
import java.io.IOException

/** Writes app files into the public Downloads collection (scoped storage). */
class DownloadsStore(private val context: Context) {
    fun save(
        sourcePath: String,
        fileName: String,
        mimeType: String,
        directory: String,
    ): Map<String, String> {
        val source = requireAppFile(sourcePath)
        require(SAFE_NAME.matches(fileName)) { "Invalid file name" }
        require(directory.split('/').all { SAFE_SEGMENT.matches(it) }) { "Invalid directory" }
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            saveWithMediaStore(source, fileName, mimeType, directory)
        } else {
            saveLegacy(source, fileName, mimeType, directory)
        }
    }

    fun delete(uriString: String) {
        val uri = Uri.parse(uriString)
        if (uri.scheme == "file") {
            File(requireNotNull(uri.path)).delete()
        } else {
            context.contentResolver.delete(uri, null, null)
        }
    }

    /** Refuses to publish anything outside this app's own storage or a picked cache file. */
    private fun requireAppFile(path: String): File {
        val file = File(path).canonicalFile
        val roots = listOfNotNull(context.cacheDir, context.filesDir, context.externalCacheDir)
        val owned = roots.any { file.path.startsWith(it.canonicalPath + File.separator) }
        require(owned && file.isFile) { "Source file is not available" }
        return file
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun saveWithMediaStore(
        source: File,
        fileName: String,
        mimeType: String,
        directory: String,
    ): Map<String, String> {
        val resolver = context.contentResolver
        val relativePath = "${Environment.DIRECTORY_DOWNLOADS}/$directory"
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, fileName)
            put(MediaStore.Downloads.MIME_TYPE, mimeType)
            put(MediaStore.Downloads.RELATIVE_PATH, relativePath)
            put(MediaStore.Downloads.IS_PENDING, 1) // Hidden until fully written.
        }
        val collection = MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val uri = resolver.insert(collection, values)
            ?: throw IOException("MediaStore rejected the file")
        try {
            resolver.openOutputStream(uri)?.use { output ->
                source.inputStream().use { it.copyTo(output) }
            } ?: throw IOException("Could not open destination")
            val done = ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }
            resolver.update(uri, done, null, null)
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
        // MediaStore may rename the file to avoid a collision.
        val savedName = resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
            ?: fileName
        return mapOf("uri" to uri.toString(), "displayPath" to "$relativePath/$savedName")
    }

    private fun saveLegacy(
        source: File,
        fileName: String,
        mimeType: String,
        directory: String,
    ): Map<String, String> {
        @Suppress("DEPRECATION")
        val downloads = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        val folder = File(downloads, directory)
        if (!folder.isDirectory && !folder.mkdirs()) throw IOException("Could not create folder")
        val target = File(folder, fileName)
        source.copyTo(target, overwrite = false)
        MediaScannerConnection.scanFile(context, arrayOf(target.path), arrayOf(mimeType), null)
        return mapOf(
            "uri" to Uri.fromFile(target).toString(),
            "displayPath" to "${Environment.DIRECTORY_DOWNLOADS}/$directory/$fileName",
        )
    }

    private companion object {
        val SAFE_NAME = Regex("^[A-Za-z0-9_\\-]+(\\.[A-Za-z0-9]+)?$")
        val SAFE_SEGMENT = Regex("^[A-Za-z0-9_\\-]+$")
    }
}
