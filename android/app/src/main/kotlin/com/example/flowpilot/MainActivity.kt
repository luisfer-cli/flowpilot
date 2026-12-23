package com.example.flowpilot

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var widgetChannel: MethodChannel? = null
    private var pendingWidgetAction: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pendingWidgetAction = intent?.getStringExtra(EXTRA_WIDGET_ACTION)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.getStringExtra(EXTRA_WIDGET_ACTION)?.let { action ->
            pendingWidgetAction = action
            widgetChannel?.let { channel ->
                channel.invokeMethod("widgetAction", action)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "flowpilot/widgets"
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "consumeWidgetAction" -> {
                        result.success(pendingWidgetAction)
                        pendingWidgetAction = null
                    }
                    "updateToday" -> {
                        val completed = call.argument<Int>("completed") ?: 0
                        val total = call.argument<Int>("total") ?: 0
                        val tasks = call.argument<List<String>>("tasks").orEmpty()
                        val isRunning = call.argument<Boolean>("timerRunning") ?: false
                        getSharedPreferences(TodayWidgetProvider.PREFS, MODE_PRIVATE)
                            .edit()
                            .putInt("completed", completed)
                            .putInt("total", total)
                            .putStringSet("tasks", tasks.toSet())
                            .putBoolean("timer_running", isRunning)
                            .apply()
                        updateWidget()
                        result.success(null)
                    }
                    "configurePeriodicExport" -> {
                        val days = call.argument<Int>("days") ?: 0
                        val databasePath = call.argument<String>("databasePath")
                        PeriodicExportScheduler.configure(this, days, databasePath)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun updateWidget() {
        val manager = AppWidgetManager.getInstance(this)
        val component = ComponentName(this, TodayWidgetProvider::class.java)
        val ids = manager.getAppWidgetIds(component)
        TodayWidgetProvider().onUpdate(this, manager, ids)
    }

    companion object {
        const val EXTRA_WIDGET_ACTION = "flowpilot.widget_action"
    }
}
