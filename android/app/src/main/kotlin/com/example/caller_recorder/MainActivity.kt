package com.example.caller_recorder

import android.content.Context
import android.media.AudioManager
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val audioChannel = "com.example.caller_recorder/audio"
    private var previousAudioMode: Int? = null
    private var previousSpeakerphoneOn: Boolean? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, audioChannel)
            .setMethodCallHandler { call, result ->
                val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                when (call.method) {
                    "enableSpeakerphone" -> {
                        try {
                            if (previousAudioMode == null) {
                                previousAudioMode = audioManager.mode
                                previousSpeakerphoneOn = audioManager.isSpeakerphoneOn
                            }
                            audioManager.mode = AudioManager.MODE_IN_CALL
                            audioManager.isSpeakerphoneOn = true
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("AUDIO_ERROR", "Failed to enable speakerphone: ${e.message}", null)
                        }
                    }
                    "restoreAudioState" -> {
                        try {
                            previousSpeakerphoneOn?.let { audioManager.isSpeakerphoneOn = it }
                            previousAudioMode?.let { audioManager.mode = it }
                            previousAudioMode = null
                            previousSpeakerphoneOn = null
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("AUDIO_ERROR", "Failed to restore audio state: ${e.message}", null)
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
}

