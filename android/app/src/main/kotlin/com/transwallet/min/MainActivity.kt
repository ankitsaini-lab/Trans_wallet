package com.trans.wallet

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.MediaStore
import java.io.File
import java.io.FileOutputStream
import com.google.android.gms.auth.api.phone.SmsRetriever
import com.google.android.gms.common.api.CommonStatusCodes
import com.google.android.gms.common.api.Status
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "com.trans.wallet/sms_user_consent"
    private val fileSaverChannelName = "com.transwallet.min/file_saver"
    private val smsConsentRequestCode = 1002
    private val pickFolderRequestCode = 1003
    private val createDocumentRequestCode = 1004

    private var smsReceiver: BroadcastReceiver? = null
    private var pendingResult: MethodChannel.Result? = null
    private var pendingFolderResult: MethodChannel.Result? = null
    private var pendingDocumentResult: MethodChannel.Result? = null
    private var pendingDocumentBytes: ByteArray? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startListening" -> {
                        val senderPhoneNumber = call.argument<String>("senderPhoneNumber")
                        startSmsUserConsent(senderPhoneNumber, result)
                    }
                    "stopListening" -> {
                        stopListening(result)
                    }
                    else -> {
                        result.notImplemented()
                    }
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, fileSaverChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickDownloadFolder" -> {
                        if (pendingFolderResult != null) {
                            pendingFolderResult?.success(null)
                            pendingFolderResult = null
                        }
                        pendingFolderResult = result
                        try {
                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                                addFlags(
                                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                                        Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
                                )
                            }
                            startActivityForResult(intent, pickFolderRequestCode)
                        } catch (e: Exception) {
                            pendingFolderResult = null
                            result.error("PICKER_FAILED", e.localizedMessage ?: "Unable to open folder picker", null)
                        }
                    }
                    "saveToTreeUri" -> {
                        val treeUriStr = call.argument<String>("treeUri")
                        val fileName = call.argument<String>("fileName")
                        val bytes = call.argument<ByteArray>("bytes")
                        val mimeType = call.argument<String>("mimeType") ?: "text/csv"
                        if (treeUriStr.isNullOrBlank() || fileName.isNullOrBlank() || bytes == null) {
                            result.error("INVALID_ARGS", "treeUri, fileName and bytes are required", null)
                            return@setMethodCallHandler
                        }
                        saveBytesToTreeUri(treeUriStr, fileName, bytes, mimeType, result)
                    }
                    "openFileUri" -> {
                        val uriStr = call.argument<String>("uri")
                        val mimeType = call.argument<String>("mimeType") ?: "text/csv"
                        if (uriStr.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "uri is required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val intent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(Uri.parse(uriStr), mimeType)
                                addFlags(
                                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                        Intent.FLAG_ACTIVITY_NEW_TASK
                                )
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("OPEN_FAILED", e.localizedMessage ?: "No app found to open this file", null)
                        }
                    }
                    "saveAsDocument" -> {
                        val fileName = call.argument<String>("fileName")
                        val bytes = call.argument<ByteArray>("bytes")
                        val mimeType = call.argument<String>("mimeType") ?: "text/csv"
                        if (fileName.isNullOrBlank() || bytes == null) {
                            result.error("INVALID_ARGS", "fileName and bytes are required", null)
                            return@setMethodCallHandler
                        }
                        if (pendingDocumentResult != null) {
                            pendingDocumentResult?.success(false)
                            pendingDocumentResult = null
                            pendingDocumentBytes = null
                        }
                        pendingDocumentResult = result
                        pendingDocumentBytes = bytes
                        try {
                            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = mimeType
                                putExtra(Intent.EXTRA_TITLE, fileName)
                            }
                            startActivityForResult(intent, createDocumentRequestCode)
                        } catch (e: Exception) {
                            pendingDocumentResult = null
                            pendingDocumentBytes = null
                            result.error("DOC_PICKER_FAILED", e.localizedMessage ?: "Unable to open Files saver", null)
                        }
                    }
                    "saveToDownloads" -> {
                        val fileName = call.argument<String>("fileName")
                        val bytes = call.argument<ByteArray>("bytes")
                        val mimeType = call.argument<String>("mimeType") ?: "text/csv"
                        if (fileName.isNullOrBlank() || bytes == null) {
                            result.error("INVALID_ARGS", "fileName and bytes are required", null)
                            return@setMethodCallHandler
                        }
                        saveBytesToDownloads(fileName, bytes, mimeType, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun saveBytesToTreeUri(
        treeUriStr: String,
        fileName: String,
        bytes: ByteArray,
        mimeType: String,
        result: MethodChannel.Result
    ) {
        try {
            val treeUri = Uri.parse(treeUriStr)
            val docId = DocumentsContract.getTreeDocumentId(treeUri)
            val parentDocUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId)
            val createdUri = DocumentsContract.createDocument(
                applicationContext.contentResolver,
                parentDocUri,
                mimeType,
                fileName
            ) ?: throw IllegalStateException("Failed to create file in selected folder")

            applicationContext.contentResolver.openOutputStream(createdUri)?.use { stream ->
                stream.write(bytes)
                stream.flush()
            } ?: throw IllegalStateException("Failed to open output stream")

            val folderLabel = treeUri.lastPathSegment?.substringAfter(':') ?: "Selected Folder"
            result.success(
                mapOf(
                    "uri" to createdUri.toString(),
                    "displayPath" to "$folderLabel/$fileName"
                )
            )
        } catch (e: Exception) {
            result.error("TREE_SAVE_FAILED", e.localizedMessage ?: "Failed to save to selected folder", null)
        }
    }

    private fun saveBytesToDownloads(
        fileName: String,
        bytes: ByteArray,
        mimeType: String,
        result: MethodChannel.Result
    ) {
        Thread {
            try {
                val normalizedMime = if (mimeType.isBlank()) "text/csv" else mimeType
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    val resolver = applicationContext.contentResolver
                    val publicDownloads = Environment.getExternalStoragePublicDirectory(
                        Environment.DIRECTORY_DOWNLOADS
                    )
                    val uniqueName = resolveUniqueDownloadName(resolver, publicDownloads, fileName)

                    var effectiveMime = normalizedMime
                    val values = ContentValues().apply {
                        put(MediaStore.Downloads.DISPLAY_NAME, uniqueName)
                        put(MediaStore.Downloads.MIME_TYPE, effectiveMime)
                        put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                        put(MediaStore.Downloads.IS_PENDING, 1)
                    }

                    var targetUri: Uri? = try {
                        resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    } catch (_: Exception) {
                        null
                    }

                    if (targetUri == null && effectiveMime == "text/csv") {
                        effectiveMime = "text/comma-separated-values"
                        values.put(MediaStore.Downloads.MIME_TYPE, effectiveMime)
                        targetUri = try {
                            resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                        } catch (_: Exception) {
                            null
                        }
                    }

                    if (targetUri != null) {
                        try {
                            resolver.openOutputStream(targetUri, "w")?.use { stream ->
                                stream.write(bytes)
                                stream.flush()
                            } ?: throw IllegalStateException("Failed to open MediaStore output stream")

                            val publishValues = ContentValues().apply {
                                put(MediaStore.Downloads.IS_PENDING, 0)
                            }
                            resolver.update(targetUri, publishValues, null, null)

                            var actualName = uniqueName
                            var actualPath: String? = null
                            var actualSize = 0L
                            @Suppress("DEPRECATION")
                            val projection = arrayOf(
                                MediaStore.MediaColumns.DISPLAY_NAME,
                                MediaStore.MediaColumns.SIZE,
                                MediaStore.MediaColumns.DATA
                            )
                            resolver.query(targetUri, projection, null, null, null)?.use { cursor ->
                                if (cursor.moveToFirst()) {
                                    val nameIdx = cursor.getColumnIndex(MediaStore.MediaColumns.DISPLAY_NAME)
                                    if (nameIdx >= 0 && !cursor.isNull(nameIdx)) {
                                        actualName = cursor.getString(nameIdx)
                                    }
                                    val sizeIdx = cursor.getColumnIndex(MediaStore.MediaColumns.SIZE)
                                    if (sizeIdx >= 0 && !cursor.isNull(sizeIdx)) {
                                        actualSize = cursor.getLong(sizeIdx)
                                    }
                                    @Suppress("DEPRECATION")
                                    val dataIdx = cursor.getColumnIndex(MediaStore.MediaColumns.DATA)
                                    if (dataIdx >= 0 && !cursor.isNull(dataIdx)) {
                                        actualPath = cursor.getString(dataIdx)
                                    }
                                }
                            }

                            val resolvedPath = actualPath ?: "/storage/emulated/0/Download/$actualName"
                            val diskFile = File(resolvedPath)
                            val verifiedOnDisk = diskFile.exists() && diskFile.length() > 0
                            if (!verifiedOnDisk && actualSize <= 0L) {
                                // Double check readable via ContentResolver stream
                                val readableBytes = resolver.openInputStream(targetUri)?.use { it.read() } ?: -1
                                if (readableBytes < 0) {
                                    throw IllegalStateException("Written CSV could not be verified in Downloads")
                                }
                            }

                            if (!actualPath.isNullOrBlank()) {
                                MediaScannerConnection.scanFile(
                                    applicationContext,
                                    arrayOf(actualPath),
                                    arrayOf(normalizedMime),
                                    null
                                )
                            }

                            runOnUiThread {
                                result.success(
                                    mapOf(
                                        "path" to resolvedPath,
                                        "displayPath" to "Downloads/$actualName",
                                        "uri" to targetUri.toString(),
                                        "size" to (if (actualSize > 0) actualSize else bytes.size.toLong())
                                    )
                                )
                            }
                            return@Thread
                        } catch (writeErr: Exception) {
                            try {
                                resolver.delete(targetUri, null, null)
                            } catch (_: Exception) {
                            }
                            // Only rethrow if legacy Download fallback below is not available (Android 11+)
                            if (Build.VERSION.SDK_INT > Build.VERSION_CODES.Q) {
                                throw writeErr
                            }
                        }
                    }

                    // Android 10 (API 29) legacy-external fallback (e.g. MIUI 11 if MediaStore insert rejects)
                    if (Build.VERSION.SDK_INT == Build.VERSION_CODES.Q &&
                        publicDownloads.exists() &&
                        publicDownloads.canWrite()
                    ) {
                        val outFile = createUniqueFile(publicDownloads, fileName)
                        FileOutputStream(outFile).use { stream ->
                            stream.write(bytes)
                            stream.flush()
                        }
                        if (!outFile.exists() || outFile.length() <= 0L) {
                            throw IllegalStateException("File verification failed after writing to Downloads")
                        }
                        MediaScannerConnection.scanFile(
                            applicationContext,
                            arrayOf(outFile.absolutePath),
                            arrayOf(normalizedMime),
                            null
                        )
                        runOnUiThread {
                            result.success(
                                mapOf(
                                    "path" to outFile.absolutePath,
                                    "displayPath" to "Downloads/${outFile.name}",
                                    "uri" to Uri.fromFile(outFile).toString(),
                                    "size" to outFile.length()
                                )
                            )
                        }
                        return@Thread
                    }

                    throw IllegalStateException("Failed to save CSV into public Downloads")
                } else {
                    @Suppress("DEPRECATION")
                    val downloadsDir = Environment.getExternalStoragePublicDirectory(
                        Environment.DIRECTORY_DOWNLOADS
                    )
                    if (!downloadsDir.exists()) {
                        downloadsDir.mkdirs()
                    }
                    val outFile = createUniqueFile(downloadsDir, fileName)
                    FileOutputStream(outFile).use { stream ->
                        stream.write(bytes)
                        stream.flush()
                    }
                    if (!outFile.exists() || outFile.length() <= 0L) {
                        throw IllegalStateException("File verification failed after writing to Downloads")
                    }
                    MediaScannerConnection.scanFile(
                        applicationContext,
                        arrayOf(outFile.absolutePath),
                        arrayOf(normalizedMime),
                        null
                    )
                    runOnUiThread {
                        result.success(
                            mapOf(
                                "path" to outFile.absolutePath,
                                "displayPath" to "Downloads/${outFile.name}",
                                "uri" to Uri.fromFile(outFile).toString(),
                                "size" to outFile.length()
                            )
                        )
                    }
                }
            } catch (e: Exception) {
                runOnUiThread {
                    result.error("SAVE_FAILED", e.localizedMessage ?: "Failed to save file", null)
                }
            }
        }.start()
    }

    private fun resolveUniqueDownloadName(
        resolver: android.content.ContentResolver,
        publicDownloads: File?,
        fileName: String
    ): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return fileName

        val dotIndex = fileName.lastIndexOf('.')
        val base = if (dotIndex > 0) fileName.substring(0, dotIndex) else fileName
        val ext = if (dotIndex > 0) fileName.substring(dotIndex) else ""

        fun existsInDownloads(candidate: String): Boolean {
            if (publicDownloads != null && File(publicDownloads, candidate).exists()) {
                return true
            }
            val projection = arrayOf(MediaStore.MediaColumns._ID)
            val selection = "${MediaStore.MediaColumns.DISPLAY_NAME} = ?"
            resolver.query(
                MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                projection,
                selection,
                arrayOf(candidate),
                null
            )?.use { cursor ->
                if (cursor.moveToFirst()) return true
            }
            return false
        }

        var candidate = fileName
        var counter = 1
        while (existsInDownloads(candidate)) {
            candidate = "$base ($counter)$ext"
            counter++
        }
        return candidate
    }

    private fun createUniqueFile(directory: File, fileName: String): File {
        var candidate = File(directory, fileName)
        if (!candidate.exists()) return candidate

        val dotIndex = fileName.lastIndexOf('.')
        val base = if (dotIndex > 0) fileName.substring(0, dotIndex) else fileName
        val ext = if (dotIndex > 0) fileName.substring(dotIndex) else ""
        var counter = 1
        while (candidate.exists()) {
            candidate = File(directory, "$base ($counter)$ext")
            counter++
        }
        return candidate
    }

    private fun startSmsUserConsent(senderPhoneNumber: String?, result: MethodChannel.Result) {
        unregisterReceiverSafely()

        // Safely notify any prior pending result that a new request took over
        pendingResult?.success(mapOf("status" to "superseded"))
        pendingResult = result

        val client = SmsRetriever.getClient(this)
        val task = client.startSmsUserConsent(senderPhoneNumber)

        task.addOnSuccessListener {
            registerSmsReceiver()
        }

        task.addOnFailureListener { e ->
            unregisterReceiverSafely()
            pendingResult?.error("START_FAILED", e.localizedMessage, null)
            pendingResult = null
        }
    }

    private fun registerSmsReceiver() {
        val intentFilter = IntentFilter(SmsRetriever.SMS_RETRIEVED_ACTION)

        smsReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action == SmsRetriever.SMS_RETRIEVED_ACTION) {
                    val extras = intent.extras ?: return
                    val status = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        extras.getParcelable(SmsRetriever.EXTRA_STATUS, Status::class.java)
                    } else {
                        @Suppress("DEPRECATION")
                        extras.getParcelable(SmsRetriever.EXTRA_STATUS)
                    } ?: return

                    when (status.statusCode) {
                        CommonStatusCodes.SUCCESS -> {
                            val consentIntent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                extras.getParcelable(SmsRetriever.EXTRA_CONSENT_INTENT, Intent::class.java)
                            } else {
                                @Suppress("DEPRECATION")
                                extras.getParcelable(SmsRetriever.EXTRA_CONSENT_INTENT)
                            }

                            if (consentIntent != null) {
                                try {
                                    startActivityForResult(consentIntent, smsConsentRequestCode)
                                } catch (e: ActivityNotFoundException) {
                                    unregisterReceiverSafely()
                                    pendingResult?.error("ACTIVITY_NOT_FOUND", e.localizedMessage, null)
                                    pendingResult = null
                                }
                            } else {
                                unregisterReceiverSafely()
                                pendingResult?.error("NO_CONSENT_INTENT", "Consent intent was null", null)
                                pendingResult = null
                            }
                        }
                        CommonStatusCodes.TIMEOUT -> {
                            unregisterReceiverSafely()
                            pendingResult?.success(mapOf("status" to "timeout"))
                            pendingResult = null
                        }
                    }
                }
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            registerReceiver(
                smsReceiver,
                intentFilter,
                SmsRetriever.SEND_PERMISSION,
                null,
                RECEIVER_EXPORTED
            )
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            registerReceiver(
                smsReceiver,
                intentFilter,
                SmsRetriever.SEND_PERMISSION,
                null
            )
        } else {
            registerReceiver(smsReceiver, intentFilter)
        }
    }

    private fun stopListening(result: MethodChannel.Result?) {
        unregisterReceiverSafely()
        pendingResult?.success(mapOf("status" to "stopped"))
        pendingResult = null
        result?.success(true)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == smsConsentRequestCode) {
            unregisterReceiverSafely()

            when (resultCode) {
                Activity.RESULT_OK -> {
                    val message = data?.getStringExtra(SmsRetriever.EXTRA_SMS_MESSAGE)
                    val regex = Regex("\\b\\d{6}\\b")
                    val code = message?.let { regex.find(it)?.value }

                    pendingResult?.success(
                        mapOf(
                            "status" to "success",
                            "sms" to message,
                            "code" to code
                        )
                    )
                }
                Activity.RESULT_CANCELED -> {
                    pendingResult?.success(mapOf("status" to "denied"))
                }
                else -> {
                    pendingResult?.success(mapOf("status" to "cancelled"))
                }
            }
            pendingResult = null
        } else if (requestCode == pickFolderRequestCode) {
            if (resultCode == Activity.RESULT_OK) {
                val treeUri = data?.data
                if (treeUri != null) {
                    try {
                        val takeFlags = (data.flags and
                            (Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION))
                        contentResolver.takePersistableUriPermission(
                            treeUri,
                            if (takeFlags != 0) takeFlags else (Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                        )
                    } catch (_: Exception) {
                    }
                    pendingFolderResult?.success(treeUri.toString())
                } else {
                    pendingFolderResult?.success(null)
                }
            } else {
                pendingFolderResult?.success(null)
            }
            pendingFolderResult = null
        } else if (requestCode == createDocumentRequestCode) {
            val bytesToWrite = pendingDocumentBytes
            val docResult = pendingDocumentResult
            pendingDocumentBytes = null
            pendingDocumentResult = null

            if (resultCode == Activity.RESULT_OK && data?.data != null && bytesToWrite != null) {
                try {
                    applicationContext.contentResolver.openOutputStream(data.data!!)?.use { stream ->
                        stream.write(bytesToWrite)
                        stream.flush()
                    } ?: throw IllegalStateException("Failed to open output stream")
                    docResult?.success(true)
                } catch (e: Exception) {
                    docResult?.error("DOC_SAVE_FAILED", e.localizedMessage ?: "Failed to save file", null)
                }
            } else {
                docResult?.success(false)
            }
        }
    }

    private fun unregisterReceiverSafely() {
        if (smsReceiver != null) {
            try {
                unregisterReceiver(smsReceiver)
            } catch (_: Exception) {
            }
            smsReceiver = null
        }
    }

    override fun onDestroy() {
        unregisterReceiverSafely()
        pendingResult = null
        super.onDestroy()
    }
}