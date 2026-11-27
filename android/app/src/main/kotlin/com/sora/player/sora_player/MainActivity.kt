package com.sora.player.sora_player

import android.content.Context
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private val channelName = "com.sora.player/widget"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "updateWidget") {
                    val title = call.argument<String>("title") ?: "Sora"
                    val artist = call.argument<String>("artist") ?: "Tap to play local music"
                    val isPlaying = call.argument<Boolean>("isPlaying") ?: false

                    val prefs = getSharedPreferences("sora_widget_prefs", Context.MODE_PRIVATE)
                    prefs.edit()
                        .putString("title", title)
                        .putString("artist", artist)
                        .putBoolean("isPlaying", isPlaying)
                        .apply()

                    SoraMusicWidgetProvider.updateAllWidgets(this)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
