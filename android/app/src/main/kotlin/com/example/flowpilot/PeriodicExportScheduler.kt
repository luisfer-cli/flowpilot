package com.example.flowpilot

import android.app.job.JobInfo
import android.app.job.JobScheduler
import android.content.ComponentName
import android.content.Context

object PeriodicExportScheduler {
    private const val JOB_ID = 7431
    private const val DAY_MS = 24L * 60 * 60 * 1000
    private const val MIN_PERIOD_MS = 15L * 60 * 1000

    fun configure(context: Context, days: Int, databasePath: String?) {
        val prefs = context.getSharedPreferences(TodayWidgetProvider.PREFS, Context.MODE_PRIVATE)
        if (days <= 0 || databasePath.isNullOrBlank()) {
            context.getSystemService(JobScheduler::class.java).cancel(JOB_ID)
            prefs.edit()
                .putInt("periodic_export_days", 0)
                .remove("export_database_path")
                .apply()
            return
        }

        prefs.edit()
            .putInt("periodic_export_days", days)
            .putString("export_database_path", databasePath)
            .apply()
        val period = maxOf(days.toLong() * DAY_MS, MIN_PERIOD_MS)
        val job = JobInfo.Builder(
            JOB_ID,
            ComponentName(context, PeriodicExportJobService::class.java)
        )
            .setPersisted(true)
            .setPeriodic(period)
            .build()
        context.getSystemService(JobScheduler::class.java).schedule(job)
    }
}
