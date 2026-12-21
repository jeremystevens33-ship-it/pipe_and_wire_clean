package com.example.pipe_and_wire_clean

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.Manifest
import android.content.Intent
import android.content.ClipData
import android.net.Uri
import android.provider.OpenableColumns
import android.view.WindowManager
import android.widget.Toast
import androidx.core.content.FileProvider
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import java.io.File
import java.io.ByteArrayOutputStream
import java.util.ArrayDeque
import java.util.UUID
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.install.model.UpdateAvailability

class MainActivity : FlutterActivity() {
    private var shareChannel: MethodChannel? = null
    private val incomingFiles = ArrayDeque<Map<String, String>>()
    private var incomingReads = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        receivePwFile(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        receivePwFile(intent)
    }

    @Suppress("DEPRECATION")
    private fun receivePwFile(source: Intent) {
        val uri = try {
            when (source.action) {
                Intent.ACTION_VIEW -> source.data
                Intent.ACTION_SEND -> source.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
                    ?: source.clipData?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.uri
                else -> null
            }
        } catch (_: RuntimeException) { null } ?: return
        if (uri.scheme !in listOf("content", "file") || incomingFiles.size + incomingReads >= 8) return
        incomingReads++
        Thread {
            try {
                val displayName = if (uri.scheme == "content") runCatching {
                    contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
                        if (it.moveToFirst()) it.getString(0) else null
                    }
                }.getOrNull() else null
                val candidate = displayName ?: uri.lastPathSegment
                val filename = when {
                    candidate?.endsWith(".pw", ignoreCase = true) == true -> candidate
                    source.type == PwDocument.MIME_TYPE -> "shared-layout.pw"
                    else -> candidate ?: ""
                }
                val contents = contentResolver.openInputStream(uri)?.use { PwDocument.read(filename, it) }
                    ?: throw IllegalArgumentException("Could not read file.")
                runOnUiThread {
                    incomingReads--
                    incomingFiles.addLast(mapOf("filename" to filename, "contents" to contents))
                    shareChannel?.invokeMethod("incomingFileAvailable", null)
                }
            } catch (_: Exception) {
                runOnUiThread {
                    incomingReads--
                    Toast.makeText(this, "Could not open this file. Choose a .pw file smaller than 1 MB.", Toast.LENGTH_LONG).show()
                }
            }
        }.start()
    }

    private var boxFullscreen = false
    private var boxVisibleBars = WindowInsetsCompat.Type.systemBars()
    private var boxCutoutMode = 0

    private fun setBoxFullscreen(enabled: Boolean) {
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        if (enabled && !boxFullscreen) {
            val insets = ViewCompat.getRootWindowInsets(window.decorView)
            boxVisibleBars = 0
            for (type in intArrayOf(WindowInsetsCompat.Type.statusBars(), WindowInsetsCompat.Type.navigationBars())) {
                if (insets == null || insets.isVisible(type)) boxVisibleBars = boxVisibleBars or type
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && enabled != boxFullscreen) {
            val attributes = window.attributes
            if (enabled) {
                boxCutoutMode = attributes.layoutInDisplayCutoutMode
                attributes.layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            } else {
                attributes.layoutInDisplayCutoutMode = boxCutoutMode
            }
            window.attributes = attributes
        }
        boxFullscreen = enabled
        if (enabled) {
            controller.systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            controller.hide(WindowInsetsCompat.Type.systemBars())
        } else {
            controller.show(boxVisibleBars)
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus && boxFullscreen) setBoxFullscreen(true)
    }

    private var fileImport: MethodChannel.Result? = null

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 7301) return
        val reply = fileImport ?: return
        fileImport = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) { reply.success(null); return }
        Thread {
            try {
                val bytes = contentResolver.openInputStream(uri)?.use { input ->
                    val output = ByteArrayOutputStream()
                    val buffer = ByteArray(8192)
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        if (output.size() + count > 1024 * 1024) throw IllegalArgumentException("File exceeds 1 MB.")
                        output.write(buffer, 0, count)
                    }
                    output.toByteArray()
                } ?: throw IllegalArgumentException("Could not open file.")
                runOnUiThread { reply.success(String(bytes, Charsets.UTF_8)) }
            } catch (_: Exception) {
                runOnUiThread { reply.error("file", "Could not read this file. Choose a Pipe & Wire file smaller than 1 MB.", null) }
            }
        }.start()
    }
    private var recognizer: SpeechRecognizer? = null
    private var pending: MethodChannel.Result? = null
    private var speechPauseMillis: Int? = null
    private var speechChannel: MethodChannel? = null
    private val handler = Handler(Looper.getMainLooper())
    private val timeout = Runnable { finish(error = "Speech timed out. Try again or type your material.") }

    private fun onDeviceAvailable(): Boolean = Build.VERSION.SDK_INT >= 31 &&
        SpeechRecognizer.isOnDeviceRecognitionAvailable(this)

    private fun available(): Boolean = onDeviceAvailable() || SpeechRecognizer.isRecognitionAvailable(this)

    private fun speechStatus(): Map<String, Any> = mapOf(
        "available" to available(),
        "mode" to if (onDeviceAvailable()) "on_device" else if (available()) "phone_service" else "unavailable",
        "message" to if (onDeviceAvailable()) "On-device voice: no internet needed."
            else if (available()) "Phone voice service: offline preferred; it may need a connection."
            else "No speech service is available. Enable a speech recognition service in phone settings, or use app typing.",
        "androidVersion" to Build.VERSION.RELEASE
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pipe_and_wire/updates")
            .setMethodCallHandler { call, result ->
                if (call.method != "check") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                AppUpdateManagerFactory.create(this).appUpdateInfo
                    .addOnSuccessListener { info ->
                        if (info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE) {
                            result.success(mapOf(
                                "version" to info.availableVersionCode().toString(),
                                "url" to "https://play.google.com/store/apps/details?id=$packageName"
                            ))
                        } else result.success(null)
                    }
                    .addOnFailureListener { result.success(null) }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pipe_and_wire/box_view")
            .setMethodCallHandler { call, result ->
                if (call.method == "fullscreen") {
                    setBoxFullscreen(call.arguments == true)
                    result.success(null)
                } else result.notImplemented()
            }
        shareChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pipe_and_wire/share")
        shareChannel!!
            .setMethodCallHandler { call, result ->
                if (call.method == "takeIncomingFile") {
                    result.success(incomingFiles.pollFirst())
                    return@setMethodCallHandler
                }
                if (call.method == "openFile") {
                    if (fileImport != null) { result.error("busy", "Finish choosing the current file first.", null); return@setMethodCallHandler }
                    fileImport = result
                    // File picking must expose Android's Back/navigation controls.
                    if (boxFullscreen) setBoxFullscreen(false)
                    WindowCompat.getInsetsController(window, window.decorView)
                        .show(WindowInsetsCompat.Type.systemBars())
                    try {
                        startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE); type = "*/*"
                        }, 7301)
                    } catch (_: Exception) { fileImport = null; result.error("file", "Could not open the file picker.", null) }
                    return@setMethodCallHandler
                }
                if (call.method == "shareFile") {
                    try {
                        val filename = call.argument<String>("filename") ?: "job-update.pw"
                        val text = call.argument<String>("text") ?: ""
                        require(Regex("[A-Za-z0-9_.-]{1,100}\\.pw").matches(filename))
                        val bytes = text.toByteArray(Charsets.UTF_8)
                        require(bytes.isNotEmpty() && bytes.size <= 1024 * 1024)
                        val folder = File(cacheDir, "pipewire_share/${UUID.randomUUID()}").apply { mkdirs() }
                        val file = File(folder, filename).apply { writeBytes(bytes) }
                        val uri = FileProvider.getUriForFile(this, "$packageName.pipewire.files", file)
                        startActivity(PwShareIntent.chooser(this, uri, filename))
                        result.success(null)
                    } catch (_: Exception) { result.error("file", "Could not share this Pipe & Wire file.", null) }
                    return@setMethodCallHandler
                }
                if (call.method != "shareText") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val text = call.argument<String>("text")
                val title = call.argument<String>("title") ?: "Share"
                if (text.isNullOrBlank()) {
                    result.error("empty", "There is no list to share.", null)
                    return@setMethodCallHandler
                }
                try {
                    val send = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_TEXT, text)
                        putExtra(Intent.EXTRA_SUBJECT, title)
                    }
                    startActivity(Intent.createChooser(send, title))
                    // Opening the chooser does not imply delivery.
                    result.success(null)
                } catch (_: Exception) {
                    result.error("share", "Could not open sharing. Please try again.", null)
                }
            }
        speechChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pipe_and_wire/offline_speech")
        speechChannel?.setMethodCallHandler { call, result ->
                when (call.method) {
                    "available" -> result.success(available())
                    "status" -> result.success(speechStatus())
                    "listen" -> {
                        if (pending != null) {
                            result.error("busy", "Microphone is already listening.", null)
                        } else if (!available()) {
                            result.error("unavailable", "No phone speech service is available. You can use app typing instead.", null)
                        } else {
                            pending = result
                            speechPauseMillis = call.argument<Number>("pauseMillis")?.toInt()?.coerceIn(1000, 5000)
                            if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                                requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 4301)
                            } else startSpeech()
                        }
                    }
                    "stop" -> {
                        if (recognizer == null && pending != null) finish(error = "Recording stopped before it began.")
                        else recognizer?.stopListening()
                        result.success(null)
                    }
                    "cancel" -> { finish(error = "Listening cancelled."); result.success(null) }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 4301 && pending != null) {
            if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) startSpeech()
            else finish(error = "Microphone permission was denied. You can type instead.")
        }
    }

    private fun startSpeech(preferOffline: Boolean = true) {
        if (pending == null) return
        try {
            // Prefer guaranteed local speech. Older phones can use their own
            // speech service without opening a keyboard. Its mode is shown in UI.
            val local = onDeviceAvailable()
            val currentRecognizer = if (local && Build.VERSION.SDK_INT >= 31)
                SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
            else SpeechRecognizer.createSpeechRecognizer(this)
            recognizer = currentRecognizer
            currentRecognizer.setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) {}
                override fun onBeginningOfSpeech() {}
                override fun onRmsChanged(rmsdB: Float) {}
                override fun onBufferReceived(buffer: ByteArray?) {}
                override fun onEndOfSpeech() {}
                override fun onPartialResults(partialResults: Bundle?) {
                    if (recognizer !== currentRecognizer || pending == null) return
                    val text = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
                    if (!text.isNullOrBlank()) speechChannel?.invokeMethod("partial", text)
                }
                override fun onEvent(eventType: Int, params: Bundle?) {}
                override fun onResults(results: Bundle?) {
                    if (recognizer !== currentRecognizer || pending == null) return
                    val text = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
                    if (text.isNullOrBlank()) finish(error = "No words recognized. Try again or type instead.")
                    else finish(text = text)
                }
                override fun onError(error: Int) {
                    if (recognizer !== currentRecognizer || pending == null) return
                    val languageUnavailable = error == SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED ||
                        error == SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE
                    if (!local && preferOffline && languageUnavailable) {
                        // A keyboard's dictation service can work even when its
                        // offline English pack is missing. Retry once with the
                        // service's default language and normal network policy.
                        val request = pending
                        recognizer = null
                        handler.removeCallbacks(timeout)
                        currentRecognizer.cancel()
                        currentRecognizer.destroy()
                        handler.postDelayed({
                            if (pending === request && pending != null && recognizer == null) startSpeech(false)
                        }, 250)
                        return
                    }
                    val message = when (error) {
                        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Microphone permission is required. You can type instead."
                        SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED, SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE ->
                            if (local) "Offline English speech is unavailable. Check your phone's speech language downloads, or type instead."
                            else "The phone speech language is unavailable. Check the speech service's language settings, or use app typing."
                        SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "No words recognized. Try again or type instead."
                        SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "The phone speech service needs a connection right now. Retry with reception, or use app typing."
                        else -> "Speech could not finish ($error). Try again or type instead."
                    }
                    finish(error = message)
                }
            })
            currentRecognizer.startListening(Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                if (preferOffline) putExtra(RecognizerIntent.EXTRA_LANGUAGE, "en-US")
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, preferOffline)
                speechPauseMillis?.let {
                    putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, it.toLong())
                    putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, it.toLong())
                }
            })
            handler.postDelayed(timeout, if (speechPauseMillis != null) 45000L else 20000L)
        } catch (_: Exception) {
            finish(error = "The phone speech service could not start. Try again or use app typing.")
        }
    }

    private fun finish(text: String? = null, error: String? = null) {
        val result = pending
        pending = null
        handler.removeCallbacks(timeout)
        val oldRecognizer = recognizer
        recognizer = null
        oldRecognizer?.cancel()
        oldRecognizer?.destroy()
        if (text != null) result?.success(text)
        else result?.error("speech", error ?: "Listening cancelled.", null)
    }

    override fun onStop() {
        finish(error = "Listening stopped when the app left the screen.")
        super.onStop()
    }

    override fun onDestroy() {
        fileImport?.error("cancelled", "File selection was interrupted. Try again.", null)
        fileImport = null
        finish(error = "Listening cancelled.")
        super.onDestroy()
    }
}
