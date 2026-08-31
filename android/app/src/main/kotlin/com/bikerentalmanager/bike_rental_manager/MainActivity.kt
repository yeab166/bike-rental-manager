package com.bikerentalmanager.bike_rental_manager

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException

class MainActivity : FlutterActivity() {

    private companion object {
        private const val PICK_DIRECTORY_REQUEST_CODE = 42
    }

    private var pendingPickResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.bikerentalmanager/folder",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openFolder" -> handleOpenFolder(call, result)
                "pickPersistentDirectory" -> handlePickPersistentDirectory(result)
                "ensureBackupFolder" -> handleEnsureBackupFolder(call, result)
                "copyFileToBackup" -> handleCopyFileToBackup(call, result)
                "listBackupFiles" -> handleListBackupFiles(call, result)
                "deleteBackupFile" -> handleDeleteBackupFile(call, result)
                "getDisplayPath" -> handleGetDisplayPath(call, result)
                "copyBackupToCache" -> handleCopyBackupToCache(call, result)
                else -> result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == PICK_DIRECTORY_REQUEST_CODE) {
            val pending = pendingPickResult
            pendingPickResult = null

            if (resultCode != Activity.RESULT_OK || data == null || data.data == null) {
                pending?.success(null)
                return
            }

            val treeUri: Uri = data.data!!
            try {
                contentResolver.takePersistableUriPermission(
                    treeUri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                )
            } catch (_: SecurityException) {
            }

            pending?.success(treeUri.toString())
        }
    }

    // ------------------------------------------------------------------
    // openFolder
    // ------------------------------------------------------------------
    private fun handleOpenFolder(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")
        if (path.isNullOrBlank()) {
            result.success(false)
            return
        }

        try {
            if (path.startsWith("content://")) {
                val uri = Uri.parse(path)
                val intent = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, DocumentsContract.Document.MIME_TYPE_DIR)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                if (intent.resolveActivity(packageManager) != null) {
                    startActivity(intent)
                    result.success(true)
                    return
                }
                result.success(false)
                return
            }

            val folder = File(path)
            if (!folder.exists() || !folder.isDirectory) {
                result.success(false)
                return
            }

            val authority = "${applicationContext.packageName}.fileprovider"
            val uri: Uri = FileProvider.getUriForFile(this, authority, folder)
            val intent =
                Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, "resource/folder")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }

            if (intent.resolveActivity(packageManager) != null) {
                startActivity(intent)
                result.success(true)
                return
            }

            val fallbackIntent =
                Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, "*/*")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }

            if (fallbackIntent.resolveActivity(packageManager) != null) {
                startActivity(fallbackIntent)
                result.success(true)
            } else {
                result.success(false)
            }
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ------------------------------------------------------------------
    // pickPersistentDirectory
    // ------------------------------------------------------------------
    private fun handlePickPersistentDirectory(result: MethodChannel.Result) {
        if (pendingPickResult != null) {
            result.success(null)
            return
        }
        pendingPickResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
        }
        startActivityForResult(intent, PICK_DIRECTORY_REQUEST_CODE)
    }

    // ------------------------------------------------------------------
    // ensureBackupFolder(root, folderNames)
    // ------------------------------------------------------------------
    private fun handleEnsureBackupFolder(call: MethodCall, result: MethodChannel.Result) {
        val root = call.argument<String>("root") ?: run {
            result.error("INVALID_ARGUMENT", "root is required", null)
            return
        }
        val folderNames = call.argument<List<String>>("folderNames") ?: emptyList()

        try {
            val resolved: String = if (root.startsWith("content://")) {
                val treeUri = Uri.parse(root)
                val rootDoc = DocumentFile.fromTreeUri(this, treeUri)
                    ?: throw IOException("Cannot resolve tree URI")
                var current: DocumentFile = rootDoc
                for (name in folderNames) {
                    var child = current.findFile(name)
                    if (child == null || !child.isDirectory) {
                        child = current.createDirectory(name)
                            ?: throw IOException("Cannot create directory $name")
                    }
                    current = child
                }
                current.uri.toString()
            } else {
                var current = File(root)
                for (name in folderNames) {
                    current = File(current, name)
                    if (!current.exists()) {
                        if (!current.mkdirs()) {
                            throw IOException("Cannot create directory ${current.absolutePath}")
                        }
                    } else if (!current.isDirectory) {
                        throw IOException("${current.absolutePath} is not a directory")
                    }
                }
                current.absolutePath
            }
            result.success(resolved)
        } catch (e: Exception) {
            result.error("CREATE_FAILED", e.message ?: "Creation failed", null)
        }
    }

    // ------------------------------------------------------------------
    // copyFileToBackup(sourceFilePath, root, folderNames, fileName)
    // returns the resolved destination "path" (content URI or FS path)
    // ------------------------------------------------------------------
    private fun handleCopyFileToBackup(call: MethodCall, result: MethodChannel.Result) {
        val sourceFilePath = call.argument<String>("sourceFilePath") ?: run {
            result.error("INVALID_ARGUMENT", "sourceFilePath is required", null)
            return
        }
        val root = call.argument<String>("root") ?: run {
            result.error("INVALID_ARGUMENT", "root is required", null)
            return
        }
        val folderNames = call.argument<List<String>>("folderNames") ?: emptyList()
        val fileName = call.argument<String>("fileName") ?: run {
            result.error("INVALID_ARGUMENT", "fileName is required", null)
            return
        }

        val sourceFile = File(sourceFilePath)
        if (!sourceFile.exists() || !sourceFile.isFile) {
            result.error("SOURCE_NOT_FOUND", "Source file not found", null)
            return
        }

        try {
            val destination: String = if (root.startsWith("content://")) {
                val treeUri = Uri.parse(root)
                val rootDoc = DocumentFile.fromTreeUri(this, treeUri)
                    ?: throw IOException("Cannot resolve tree URI")
                var current: DocumentFile = rootDoc
                for (name in folderNames) {
                    var child = current.findFile(name)
                    if (child == null || !child.isDirectory) {
                        child = current.createDirectory(name)
                            ?: throw IOException("Cannot create directory $name")
                    }
                    current = child
                }
                var target = current.findFile(fileName)
                if (target != null && target.exists()) {
                    target.delete()
                }
                target = current.createFile("application/octet-stream", fileName)
                    ?: throw IOException("Cannot create file $fileName")

                FileInputStream(sourceFile).use { input ->
                    contentResolver.openOutputStream(target.uri)?.use { output ->
                        input.copyTo(output)
                    } ?: throw IOException("Cannot open output stream")
                }
                target.uri.toString()
            } else {
                var current = File(root)
                for (name in folderNames) {
                    current = File(current, name)
                    if (!current.exists()) {
                        if (!current.mkdirs()) {
                            throw IOException("Cannot create directory ${current.absolutePath}")
                        }
                    } else if (!current.isDirectory) {
                        throw IOException("${current.absolutePath} is not a directory")
                    }
                }
                val targetFile = File(current, fileName)
                FileInputStream(sourceFile).use { input ->
                    FileOutputStream(targetFile).use { output ->
                        input.copyTo(output)
                    }
                }
                targetFile.absolutePath
            }
            result.success(destination)
        } catch (e: Exception) {
            result.error("COPY_FAILED", e.message ?: "Copy failed", null)
        }
    }

    // ------------------------------------------------------------------
    // listBackupFiles(root, folderNames) -> List<Map<String, Any>>
    // Map keys: path (String), name (String), size (Long), lastModified (Long)
    // ------------------------------------------------------------------
    private fun handleListBackupFiles(call: MethodCall, result: MethodChannel.Result) {
        val root = call.argument<String>("root") ?: run {
            result.success(emptyList<Map<String, Any>>())
            return
        }
        val folderNames = call.argument<List<String>>("folderNames") ?: emptyList()

        try {
            val entries: MutableList<Map<String, Any>> = mutableListOf()

            if (root.startsWith("content://")) {
                val treeUri = Uri.parse(root)
                val rootDoc = DocumentFile.fromTreeUri(this, treeUri)
                    ?: run { result.success(emptyList<Map<String, Any>>()); return }
                var current: DocumentFile = rootDoc
                for (name in folderNames) {
                    val child = current.findFile(name)
                    if (child == null || !child.isDirectory) {
                        result.success(emptyList<Map<String, Any>>())
                        return
                    }
                    current = child
                }
                for (child in current.listFiles()) {
                    if (!child.isFile) continue
                    val name = child.name ?: continue
                    if (!name.endsWith(".db")) continue
                    if (name.startsWith("auto_backup_before_restore_")) continue
                    entries.add(
                        mapOf(
                            "path" to child.uri.toString(),
                            "name" to name,
                            "size" to (child.length()),
                            "lastModified" to (child.lastModified())
                        )
                    )
                }
            } else {
                var current = File(root)
                for (name in folderNames) {
                    current = File(current, name)
                    if (!current.exists() || !current.isDirectory) {
                        result.success(emptyList<Map<String, Any>>())
                        return
                    }
                }
                val files = current.listFiles() ?: emptyArray()
                for (file in files) {
                    if (!file.isFile) continue
                    val name = file.name
                    if (!name.endsWith(".db")) continue
                    if (name.startsWith("auto_backup_before_restore_")) continue
                    entries.add(
                        mapOf(
                            "path" to file.absolutePath,
                            "name" to name,
                            "size" to file.length(),
                            "lastModified" to file.lastModified()
                        )
                    )
                }
            }

            result.success(entries)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

    // ------------------------------------------------------------------
    // deleteBackupFile(root, folderNames, fileName)
    // deletes both .db and _metadata.json files
    // ------------------------------------------------------------------
    private fun handleDeleteBackupFile(call: MethodCall, result: MethodChannel.Result) {
        val root = call.argument<String>("root") ?: run {
            result.success(false)
            return
        }
        val folderNames = call.argument<List<String>>("folderNames") ?: emptyList()
        val fileName = call.argument<String>("fileName") ?: run {
            result.success(false)
            return
        }
        val metaFileName = fileName.replace(".db", "_metadata.json")

        try {
            if (root.startsWith("content://")) {
                val treeUri = Uri.parse(root)
                val rootDoc = DocumentFile.fromTreeUri(this, treeUri)
                    ?: run { result.success(false); return }
                var current: DocumentFile = rootDoc
                for (name in folderNames) {
                    val child = current.findFile(name)
                    if (child == null || !child.isDirectory) {
                        result.success(false)
                        return
                    }
                    current = child
                }
                var deletedAny = false
                current.findFile(fileName)?.let {
                    if (it.delete()) deletedAny = true
                }
                current.findFile(metaFileName)?.let {
                    it.delete()
                }
                result.success(deletedAny)
            } else {
                var current = File(root)
                for (name in folderNames) {
                    current = File(current, name)
                    if (!current.exists() || !current.isDirectory) {
                        result.success(false)
                        return
                    }
                }
                val target = File(current, fileName)
                val meta = File(current, metaFileName)
                var deletedAny = false
                if (target.exists()) {
                    if (target.delete()) deletedAny = true
                }
                if (meta.exists()) meta.delete()
                result.success(deletedAny)
            }
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ------------------------------------------------------------------
    // getDisplayPath(root, folderNames) -> user-friendly display string
    // ------------------------------------------------------------------
    private fun handleGetDisplayPath(call: MethodCall, result: MethodChannel.Result) {
        val root = call.argument<String>("root")
        if (root.isNullOrBlank()) {
            result.success(null)
            return
        }
        val folderNames = call.argument<List<String>>("folderNames") ?: emptyList()

        try {
            if (root.startsWith("content://")) {
                val treeUri = Uri.parse(root)
                val docId = try {
                    DocumentsContract.getTreeDocumentId(treeUri)
                } catch (_: Exception) {
                    treeUri.lastPathSegment ?: treeUri.toString()
                }
                val base = if (docId.contains(':')) {
                    val parts = docId.split(':', limit = 2)
                    if (parts[0].equals("primary", ignoreCase = true)) {
                        "Internal Storage/" + parts.getOrNull(1).orEmpty()
                    } else {
                        "SD Card/" + parts.getOrNull(1).orEmpty()
                    }
                } else {
                    docId
                }
                val full = if (folderNames.isEmpty()) base else base + "/" + folderNames.joinToString("/")
                result.success(full)
            } else {
                var current = File(root)
                for (name in folderNames) {
                    current = File(current, name)
                }
                result.success(current.absolutePath)
            }
        } catch (_: Exception) {
            if (root.startsWith("content://")) {
                result.success(root)
            } else {
                result.success(root)
            }
        }
    }

    // ------------------------------------------------------------------
    // copyBackupToCache(root, folderNames, fileName, cacheDir) -> cacheFilePath
    // Used by restore to read backup files into app-accessible cache
    // ------------------------------------------------------------------
    private fun handleCopyBackupToCache(call: MethodCall, result: MethodChannel.Result) {
        val root = call.argument<String>("root") ?: run {
            result.error("INVALID_ARGUMENT", "root is required", null)
            return
        }
        val folderNames = call.argument<List<String>>("folderNames") ?: emptyList()
        val fileName = call.argument<String>("fileName") ?: run {
            result.error("INVALID_ARGUMENT", "fileName is required", null)
            return
        }
        val cacheDirPath = call.argument<String>("cacheDir") ?: run {
            result.error("INVALID_ARGUMENT", "cacheDir is required", null)
            return
        }

        try {
            val cacheDir = File(cacheDirPath)
            if (!cacheDir.exists()) cacheDir.mkdirs()
            val destFile = File(cacheDir, fileName)

            if (root.startsWith("content://")) {
                val treeUri = Uri.parse(root)
                val rootDoc = DocumentFile.fromTreeUri(this, treeUri)
                    ?: throw IOException("Cannot resolve tree URI")
                var current: DocumentFile = rootDoc
                for (name in folderNames) {
                    val child = current.findFile(name)
                    if (child == null || !child.isDirectory) {
                        throw IOException("Directory $name not found")
                    }
                    current = child
                }
                val targetDoc = current.findFile(fileName)
                    ?: throw IOException("File $fileName not found")

                contentResolver.openInputStream(targetDoc.uri)?.use { input ->
                    FileOutputStream(destFile).use { output ->
                        input.copyTo(output)
                    }
                } ?: throw IOException("Cannot open input stream")
            } else {
                var current = File(root)
                for (name in folderNames) {
                    current = File(current, name)
                    if (!current.exists() || !current.isDirectory) {
                        throw IOException("Directory $name not found")
                    }
                }
                val src = File(current, fileName)
                if (!src.exists()) throw IOException("File $fileName not found")
                FileInputStream(src).use { input ->
                    FileOutputStream(destFile).use { output ->
                        input.copyTo(output)
                    }
                }
            }
            result.success(destFile.absolutePath)
        } catch (e: Exception) {
            result.error("COPY_FAILED", e.message ?: "Copy failed", null)
        }
    }
}
