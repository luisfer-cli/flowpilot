package com.example.flowpilot

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class TodayWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        manager: AppWidgetManager,
        ids: IntArray
    ) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val completed = prefs.getInt("completed", 0)
        val total = prefs.getInt("total", 0)
        val tasks = prefs.getStringSet("tasks", emptySet()).orEmpty().toList()
        val isRunning = prefs.getBoolean("timer_running", false)
        ids.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.widget_today)
            views.setViewVisibility(
                R.id.widget_start,
                if (isRunning) android.view.View.GONE else android.view.View.VISIBLE
            )
            views.setViewVisibility(
                R.id.widget_stop,
                if (isRunning) android.view.View.VISIBLE else android.view.View.GONE
            )
            views.setOnClickPendingIntent(
                R.id.widget_start,
                actionIntent(context, "start", id * 2)
            )
            views.setOnClickPendingIntent(
                R.id.widget_stop,
                actionIntent(context, "stop", id * 2 + 1)
            )
            views.setTextViewText(R.id.widget_progress, "$completed de $total completadas")
            views.setTextViewText(
                R.id.widget_tasks,
                if (tasks.isEmpty()) "Todo despejado" else tasks.joinToString("\n") { "• $it" }
            )
            manager.updateAppWidget(id, views)
        }
    }

    private fun actionIntent(context: Context, action: String, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .putExtra(MainActivity.EXTRA_WIDGET_ACTION, action)
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    companion object {
        const val PREFS = "flowpilot_widget"
    }
}
