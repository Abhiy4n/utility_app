package com.example.finance_tracker

import android.app.RecoverableSecurityException
import android.content.ContentUris
import android.content.ContentValues
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts
import com.ryanheise.audioservice.AudioServiceFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : AudioServiceFragmentActivity() {
    private val channelName = "com.example.finance_tracker/media"

    private data class PendingOp(
        val result: MethodChannel.Result,
        val kind: String,
        val uri: String?,
        val path: String?,
        val title: String?,
        val artist: String?,
    )

    private var pendingOp: PendingOp? = null

    private val permissionLauncher = registerForActivityResult(
        ActivityResultContracts.StartIntentSenderForResult(),
    ) { activityResult ->
        val op = pendingOp
        pendingOp = null
        if (op == null) return@registerForActivityResult
        if (activityResult.resultCode != RESULT_OK) {
            op.result.success(mapOf("ok" to false, "error" to "Permission denied."))
            return@registerForActivityResult
        }
        when (op.kind) {
            "deleteRequest" -> {
                val leftover = op.path?.let { File(it) }
                if (leftover != null && leftover.exists()) leftover.delete()
                op.result.success(
                    mapOf("ok" to true, "path" to op.path, "uri" to op.uri),
                )
            }
            "writeThenDelete" -> op.result.success(deleteAudio(op.uri, op.path))
            "writeThenRename" -> op.result.success(
                renameAudio(op.uri, op.path, op.title.orEmpty(), op.artist),
            )
            else -> op.result.success(mapOf("ok" to false, "error" to "Unknown action."))
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "queryAudio" -> result.success(queryAudio())
                    "loadArtwork" -> result.success(loadArtwork(call.arguments as? String))
                    "deleteAudio" -> handleDelete(
                        call.argument("uri"),
                        call.argument("path"),
                        result,
                    )
                    "renameAudio" -> handleRename(
                        call.argument("uri"),
                        call.argument("path"),
                        call.argument("title"),
                        call.argument("artist"),
                        result,
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun queryAudio(): List<Map<String, String?>> {
        val songs = mutableListOf<Map<String, String?>>()
        val collection = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.DURATION,
        )
        val selection = "${MediaStore.Audio.Media.IS_MUSIC} != 0"
        contentResolver.query(
            collection,
            projection,
            selection,
            null,
            "${MediaStore.Audio.Media.TITLE} ASC",
        )?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val dataCol = cursor.getColumnIndex(MediaStore.Audio.Media.DATA)
            val albumIdCol = cursor.getColumnIndex(MediaStore.Audio.Media.ALBUM_ID)
            val durationCol = cursor.getColumnIndex(MediaStore.Audio.Media.DURATION)
            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val uri = ContentUris.withAppendedId(collection, id).toString()
                val path = if (dataCol >= 0) cursor.getString(dataCol) else null
                val albumId = if (albumIdCol >= 0) cursor.getLong(albumIdCol).toString() else null
                val durationMs = if (durationCol >= 0) cursor.getLong(durationCol).toString() else null
                songs.add(
                    mapOf(
                        "title" to cursor.getString(titleCol),
                        "artist" to cursor.getString(artistCol),
                        "path" to path,
                        "uri" to uri,
                        "albumId" to albumId,
                        "durationMs" to durationMs,
                    ),
                )
            }
        }
        return songs
    }

    private fun loadArtwork(albumId: String?): ByteArray? {
        val id = albumId?.toLongOrNull() ?: return null
        if (id <= 0L) return null
        val uri = ContentUris.withAppendedId(
            Uri.parse("content://media/external/audio/albumart"),
            id,
        )
        return try {
            contentResolver.openInputStream(uri)?.use { it.readBytes() }
        } catch (_: Exception) {
            null
        }
    }

    private fun handleDelete(uri: String?, path: String?, result: MethodChannel.Result) {
        val firstTry = deleteAudio(uri, path)
        if (firstTry["ok"] == true) {
            result.success(firstTry)
            return
        }
        val resolvedUri = resolveUri(uri, path)
        if (resolvedUri != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            pendingOp = PendingOp(result, "deleteRequest", resolvedUri.toString(), path, null, null)
            val request = MediaStore.createDeleteRequest(contentResolver, listOf(resolvedUri))
            permissionLauncher.launch(IntentSenderRequest.Builder(request.intentSender).build())
            return
        }
        if (resolvedUri != null && Build.VERSION.SDK_INT == Build.VERSION_CODES.Q) {
            try {
                contentResolver.delete(resolvedUri, null, null)
                result.success(mapOf("ok" to true, "path" to path, "uri" to resolvedUri.toString()))
            } catch (error: RecoverableSecurityException) {
                pendingOp = PendingOp(result, "writeThenDelete", resolvedUri.toString(), path, null, null)
                permissionLauncher.launch(
                    IntentSenderRequest.Builder(error.userAction.actionIntent.intentSender).build(),
                )
            } catch (_: SecurityException) {
                result.success(firstTry)
            }
            return
        }
        result.success(firstTry)
    }

    private fun handleRename(
        uri: String?,
        path: String?,
        title: String?,
        artist: String?,
        result: MethodChannel.Result,
    ) {
        val trimmed = title?.trim().orEmpty()
        if (trimmed.isEmpty()) {
            result.success(mapOf("ok" to false, "error" to "Name cannot be empty."))
            return
        }
        val firstTry = renameAudio(uri, path, trimmed, artist)
        if (firstTry["ok"] == true) {
            result.success(firstTry)
            return
        }
        val resolvedUri = resolveUri(uri, path)
        if (resolvedUri != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            pendingOp = PendingOp(
                result,
                "writeThenRename",
                resolvedUri.toString(),
                path,
                trimmed,
                artist,
            )
            val request = MediaStore.createWriteRequest(contentResolver, listOf(resolvedUri))
            permissionLauncher.launch(IntentSenderRequest.Builder(request.intentSender).build())
            return
        }
        if (resolvedUri != null && Build.VERSION.SDK_INT == Build.VERSION_CODES.Q) {
            try {
                result.success(renameAudio(resolvedUri.toString(), path, trimmed, artist))
            } catch (error: RecoverableSecurityException) {
                pendingOp = PendingOp(
                    result,
                    "writeThenRename",
                    resolvedUri.toString(),
                    path,
                    trimmed,
                    artist,
                )
                permissionLauncher.launch(
                    IntentSenderRequest.Builder(error.userAction.actionIntent.intentSender).build(),
                )
            }
            return
        }
        result.success(firstTry)
    }

    private fun deleteAudio(uriString: String?, path: String?): Map<String, Any?> {
        val uri = resolveUri(uriString, path)
        var deleted = false
        if (uri != null) {
            try {
                deleted = contentResolver.delete(uri, null, null) > 0
            } catch (_: SecurityException) {
                deleted = false
            }
        }
        if (!path.isNullOrBlank()) {
            val file = File(path)
            if (file.exists()) {
                deleted = file.delete() || deleted
            } else if (deleted) {
                deleted = true
            }
        }
        return if (deleted) {
            mapOf("ok" to true, "path" to path, "uri" to uri?.toString())
        } else {
            mapOf("ok" to false, "error" to "Could not delete this file.")
        }
    }

    private fun renameAudio(
        uriString: String?,
        path: String?,
        title: String,
        artist: String?,
    ): Map<String, Any?> {
        val safeTitle = sanitizeName(title)
        val ext = extensionOf(path)
        var newPath = path
        if (!path.isNullOrBlank()) {
            val file = File(path)
            if (file.exists()) {
                val target = File(file.parentFile, "$safeTitle$ext")
                if (target.absolutePath != file.absolutePath) {
                    if (target.exists()) {
                        return mapOf(
                            "ok" to false,
                            "error" to "A file with that name already exists.",
                        )
                    }
                    if (file.renameTo(target)) {
                        newPath = target.absolutePath
                    }
                }
            }
        }

        val uri = resolveUri(uriString, path) ?: resolveUri(uriString, newPath)
        if (uri != null) {
            val values = ContentValues().apply {
                put(MediaStore.Audio.Media.TITLE, title.trim())
                put(MediaStore.Audio.Media.DISPLAY_NAME, "$safeTitle$ext")
                if (!artist.isNullOrBlank()) {
                    put(MediaStore.Audio.Media.ARTIST, artist.trim())
                }
                if (!newPath.isNullOrBlank() && Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                    put(MediaStore.Audio.Media.DATA, newPath)
                }
            }
            try {
                contentResolver.update(uri, values, null, null)
            } catch (_: SecurityException) {
                return mapOf("ok" to false, "error" to "Could not rename this file.")
            }
        } else if (newPath == path) {
            return mapOf("ok" to false, "error" to "Could not rename this file.")
        }

        return mapOf(
            "ok" to true,
            "path" to newPath,
            "uri" to (uri?.toString() ?: uriString),
            "title" to title.trim(),
            "artist" to artist?.trim(),
        )
    }

    private fun resolveUri(uriString: String?, path: String?): Uri? {
        if (!uriString.isNullOrBlank()) return Uri.parse(uriString)
        if (path.isNullOrBlank()) return null
        return contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            arrayOf(MediaStore.Audio.Media._ID),
            "${MediaStore.Audio.Media.DATA} = ?",
            arrayOf(path),
            null,
        )?.use { cursor ->
            if (!cursor.moveToFirst()) return@use null
            ContentUris.withAppendedId(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                cursor.getLong(0),
            )
        }
    }

    private fun sanitizeName(title: String): String {
        val stripped = title.trim().replace(
            Regex("\\.(mp3|m4a|aac|wav|ogg|flac)$", RegexOption.IGNORE_CASE),
            "",
        )
        val cleaned = stripped.replace(Regex("[\\\\/:*?\"<>|]"), "_")
        return cleaned.ifBlank { "Untitled" }
    }

    private fun extensionOf(path: String?): String {
        val name = path?.substringAfterLast('/') ?: return ".mp3"
        val ext = name.substringAfterLast('.', missingDelimiterValue = "")
        return if (ext.isBlank()) ".mp3" else ".$ext"
    }
}
