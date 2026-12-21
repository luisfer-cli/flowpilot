package com.example.flowpilot

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "flowpilot/widgets")
            .setMethodCallHandler { call, result ->
                if (call.method != "updateToday") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val completed = call.argument<Int>("completed") ?: 0
                val total = call.argument<Int>("total") ?: 0
                val tasks = call.argument<List<String>>("tasks").orEmpty()
                getSharedPreferences(TodayWidgetProvider.PREFS, MODE_PRIVATE)
                    .edit()
                    .putInt("completed", completed)
                    .putInt("total", total)
                    .putStringSet("tasks", tasks.toSet())
                    .apply()
                val manager = AppWidgetManager.getInstance(this)
                val component = ComponentName(this, TodayWidgetProvider::class.java)
                val ids = manager.getAppWidgetIds(component)
                TodayWidgetProvider().onUpdate(this, manager, ids)
                result.success(null)
            }
    }
}
