package com.example.caller_recorder

import android.content.Context
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.provider.Settings
import android.text.TextUtils
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val audioChannel = "com.example.caller_recorder/audio"

    private var previousSpeakerphoneOn: Boolean? = null
    private var changedCommunicationDevice: Boolean = false

    private var mediaRecorder: MediaRecorder? = null
    private var currentOutputPath: String? = null
    private var maxPeakAmplitude: Int = 0
    private var activeAudioSourceName: String = "mic"
    private val handler = Handler(Looper.getMainLooper())
    private var amplitudeRunnable: Runnable? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, audioChannel)
            .setMethodCallHandler { call, result ->
                val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                when (call.method) {
                    "enableSpeakerphone" -> {
                        try {
                            val enabled = enableSpeakerphoneModern(audioManager)
                            result.success(enabled)
                        } catch (e: Exception) {
                            result.error("AUDIO_ERROR", "Failed to enable speakerphone: ${e.message}", null)
                        }
                    }

                    "restoreAudioState" -> {
                        try {
                            restoreSpeakerphoneModern(audioManager)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("AUDIO_ERROR", "Failed to restore audio state: ${e.message}", null)
                        }
                    }

                    "isHeadsetConnected" -> {
                        result.success(isHeadsetConnected(audioManager))
                    }

                    "isAccessibilityEnabled" -> {
                        result.success(isAccessibilityServiceEnabled())
                    }

                    "openAccessibilitySettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("SETTINGS_ERROR", "Failed to open Accessibility Settings: ${e.message}", null)
                        }
                    }

                    "startNativeRecording" -> {
                        val filePath = call.argument<String>("filePath")
                        val bitRate = call.argument<Int>("bitRate") ?: 128000
                        val sampleRate = call.argument<Int>("sampleRate") ?: 44100
                        val sourceName = call.argument<String>("audioSource") ?: "voice_recognition"

                        if (filePath.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "filePath is required", null)
                            return@setMethodCallHandler
                        }

                        try {
                            val usedSource = startNativeRecording(
                                filePath = filePath,
                                bitRate = bitRate,
                                sampleRate = sampleRate,
                                requestedSource = sourceName,
                            )
                            result.success(usedSource)
                        } catch (e: Exception) {
                            releaseRecorder()
                            result.error("RECORD_ERROR", "Native recording failed: ${e.message}", null)
                        }
                    }

                    "stopNativeRecording" -> {
                        try {
                            val info = stopNativeRecording()
                            result.success(info)
                        } catch (e: Exception) {
                            releaseRecorder()
                            result.error("RECORD_ERROR", "Failed to stop native recording: ${e.message}", null)
                        }
                    }

                    "getAvailableStorageBytes" -> {
                        try {
                            val stat = StatFs(filesDir.path)
                            result.success(stat.availableBytes)
                        } catch (e: Exception) {
                            result.error("STORAGE_ERROR", "Failed to check storage: ${e.message}", null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun enableSpeakerphoneModern(audioManager: AudioManager): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val speakerDevice = audioManager.availableCommunicationDevices.firstOrNull {
                it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER
            }
            if (speakerDevice != null) {
                val ok = audioManager.setCommunicationDevice(speakerDevice)
                if (ok) {
                    changedCommunicationDevice = true
                    return true
                }
            }
        }

        // Fallback for older Android versions or OEMs where setCommunicationDevice returns false.
        if (previousSpeakerphoneOn == null) {
            @Suppress("DEPRECATION")
            previousSpeakerphoneOn = audioManager.isSpeakerphoneOn
        }
        @Suppress("DEPRECATION")
        audioManager.isSpeakerphoneOn = true
        return true
    }

    private fun restoreSpeakerphoneModern(audioManager: AudioManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && changedCommunicationDevice) {
            audioManager.clearCommunicationDevice()
            changedCommunicationDevice = false
        }
        previousSpeakerphoneOn?.let { prev ->
            @Suppress("DEPRECATION")
            audioManager.isSpeakerphoneOn = prev
            previousSpeakerphoneOn = null
        }
    }

    private fun isHeadsetConnected(audioManager: AudioManager): Boolean {
        val outputs = audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
        return outputs.any { device ->
            when (device.type) {
                AudioDeviceInfo.TYPE_WIRED_HEADSET,
                AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
                AudioDeviceInfo.TYPE_USB_HEADSET,
                AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
                AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
                AudioDeviceInfo.TYPE_BLE_HEADSET -> true
                else -> false
            }
        }
    }

    private fun startNativeRecording(
        filePath: String,
        bitRate: Int,
        sampleRate: Int,
        requestedSource: String,
    ): String {
        releaseRecorder()

        val candidates = buildSourceCandidates(requestedSource)
        var lastError: Exception? = null

        for ((name, sourceConst) in candidates) {
            try {
                val recorder = createMediaRecorder()
                recorder.setAudioSource(sourceConst)
                recorder.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                recorder.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
                recorder.setAudioEncodingBitRate(bitRate)
                recorder.setAudioSamplingRate(sampleRate)
                recorder.setAudioChannels(1)
                recorder.setOutputFile(filePath)
                recorder.prepare()
                recorder.start()

                mediaRecorder = recorder
                currentOutputPath = filePath
                activeAudioSourceName = name
                maxPeakAmplitude = 0
                startAmplitudePolling()
                return name
            } catch (e: Exception) {
                lastError = e
                releaseRecorder()
            }
        }

        throw lastError ?: IllegalStateException("No supported audio source could start recording.")
    }

    private fun buildSourceCandidates(requestedSource: String): List<Pair<String, Int>> {
        val allSources = mapOf(
            "voice_recognition" to MediaRecorder.AudioSource.VOICE_RECOGNITION,
            "voice_communication" to MediaRecorder.AudioSource.VOICE_COMMUNICATION,
            "voice_call" to MediaRecorder.AudioSource.VOICE_CALL,
            "unprocessed" to MediaRecorder.AudioSource.UNPROCESSED,
            "mic" to MediaRecorder.AudioSource.MIC,
        )

        val preferred = allSources[requestedSource] ?: MediaRecorder.AudioSource.VOICE_RECOGNITION
        val preferredName = if (allSources.containsKey(requestedSource)) requestedSource else "voice_recognition"

        val ordered = mutableListOf<Pair<String, Int>>()
        ordered.add(preferredName to preferred)

        // Safe automatic fallbacks if the OEM rejects the requested audio source.
        val fallbacks = listOf(
            "voice_recognition" to MediaRecorder.AudioSource.VOICE_RECOGNITION,
            "voice_communication" to MediaRecorder.AudioSource.VOICE_COMMUNICATION,
            "mic" to MediaRecorder.AudioSource.MIC,
        )
        for (item in fallbacks) {
            if (ordered.none { it.first == item.first }) {
                ordered.add(item)
            }
        }
        return ordered
    }

    private fun createMediaRecorder(): MediaRecorder {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            MediaRecorder(this)
        } else {
            @Suppress("DEPRECATION")
            MediaRecorder()
        }
    }

    private fun startAmplitudePolling() {
        stopAmplitudePolling()
        val runnable = object : Runnable {
            override fun run() {
                try {
                    val amp = mediaRecorder?.maxAmplitude ?: 0
                    if (amp > maxPeakAmplitude) {
                        maxPeakAmplitude = amp
                    }
                } catch (_: Exception) {
                    // Ignore transient amplitude read errors.
                }
                if (mediaRecorder != null) {
                    handler.postDelayed(this, 250L)
                }
            }
        }
        amplitudeRunnable = runnable
        handler.postDelayed(runnable, 250L)
    }

    private fun stopAmplitudePolling() {
        amplitudeRunnable?.let { handler.removeCallbacks(it) }
        amplitudeRunnable = null
    }

    private fun stopNativeRecording(): Map<String, Any?> {
        stopAmplitudePolling()

        val recorder = mediaRecorder
        val outputPath = currentOutputPath
        val peak = maxPeakAmplitude
        val usedSource = activeAudioSourceName

        if (recorder != null) {
            try {
                val finalAmp = recorder.maxAmplitude
                if (finalAmp > maxPeakAmplitude) {
                    maxPeakAmplitude = finalAmp
                }
            } catch (_: Exception) {
            }
            try {
                recorder.stop()
            } catch (_: Exception) {
                // MediaRecorder.stop() throws RuntimeException if called immediately after start.
            }
        }

        val finalPeak = maxOf(peak, maxPeakAmplitude)
        releaseRecorder()

        return mapOf(
            "filePath" to outputPath,
            "maxAmplitude" to finalPeak,
            "isSilent" to (finalPeak < 150),
            "audioSource" to usedSource,
        )
    }

    private fun releaseRecorder() {
        stopAmplitudePolling()
        try {
            mediaRecorder?.reset()
        } catch (_: Exception) {
        }
        try {
            mediaRecorder?.release()
        } catch (_: Exception) {
        }
        mediaRecorder = null
        currentOutputPath = null
        maxPeakAmplitude = 0
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val expectedService = "$packageName/${CallRecorderAccessibilityService::class.java.name}"
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false

        val splitter = TextUtils.SimpleStringSplitter(':')
        splitter.setString(enabledServices)
        while (splitter.hasNext()) {
            val componentName = splitter.next()
            if (componentName.equals(expectedService, ignoreCase = true)) {
                return true
            }
        }
        return false
    }

    override fun onDestroy() {
        releaseRecorder()
        super.onDestroy()
    }
}
