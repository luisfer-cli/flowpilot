package com.example.flowpilot

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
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
        ids.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.widget_today)
            views.setTextViewText(R.id.widget_progress, "$completed de $total completadas")
            views.setTextViewText(
                R.id.widget_tasks,
                if (tasks.isEmpty()) "Todo despejado" else tasks.joinToString("\n") { "• $it" }
            )
            manager.updateAppWidget(id, views)
        }
    }

    companion object {
        const val PREFS = "flowpilot_widget"
    }
}
