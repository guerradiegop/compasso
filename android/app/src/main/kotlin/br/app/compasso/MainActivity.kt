package br.app.compasso

import android.os.Build
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var fullscreen = false
    private var previousFlags = 0
    private var previousBehavior = 0

    @Suppress("DEPRECATION")
    private fun setPresentationView(enabled: Boolean) {
        val decor = window.decorView
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val controller = window.insetsController ?: return
            if (enabled) {
                if (!fullscreen) previousBehavior = controller.systemBarsBehavior
                controller.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                controller.hide(WindowInsets.Type.systemBars())
            } else {
                controller.systemBarsBehavior = previousBehavior
                controller.show(WindowInsets.Type.systemBars())
            }
        } else if (enabled) {
            if (!fullscreen) previousFlags = decor.systemUiVisibility
            decor.systemUiVisibility = previousFlags or View.SYSTEM_UI_FLAG_FULLSCREEN or
                View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
        } else {
            decor.systemUiVisibility = previousFlags
        }
        fullscreen = enabled
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus && fullscreen) setPresentationView(true)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val prefs = getSharedPreferences("compasso", MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "compasso/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "load" -> result.success(prefs.getString("state", null))
                    "save" -> {
                        val payload = call.arguments as String
                        if (prefs.edit().putString("state", payload).commit()) result.success(null)
                        else result.error("write", "Falha ao salvar no dispositivo", null)
                    }
                    "fullscreen" -> {
                        setPresentationView(call.arguments == true)
                        result.success(null)
                    }
                    "awake" -> {
                        if (call.arguments == true) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
