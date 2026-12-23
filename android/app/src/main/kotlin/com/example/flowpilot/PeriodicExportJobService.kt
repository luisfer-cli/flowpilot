package com.example.flowpilot

import android.app.job.JobParameters
import android.app.job.JobService
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import android.util.Base64
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors

class PeriodicExportJobService : JobService() {
    private val executor = Executors.newSingleThreadExecutor()

    override fun onStartJob(params: JobParameters): Boolean {
        executor.execute {
            val succeeded = runCatching { writeExports() }.isSuccess
            jobFinished(params, !succeeded)
        }
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean = true

    override fun onDestroy() {
        executor.shutdownNow()
        super.onDestroy()
    }

    private fun writeExports() {
        val prefs = getSharedPreferences(TodayWidgetProvider.PREFS, MODE_PRIVATE)
        val path = prefs.getString("export_database_path", null) ?: return
        val days = prefs.getInt("periodic_export_days", 0)
        if (days <= 0) return

        val now = System.currentTimeMillis()
        val last = prefs.getLong("periodic_export_last_at", 0L)
        if (last > 0 && now - last < days * DAY_MS) return

        val db = SQLiteDatabase.openDatabase(
            path,
            null,
            SQLiteDatabase.OPEN_READONLY or SQLiteDatabase.NO_LOCALIZED_COLLATORS
        )
        try {
            val tables = JSONObject()
            TABLES.forEach { table ->
                val rows = JSONArray()
                db.rawQuery("SELECT * FROM \"$table\"", null).use { cursor ->
                    while (cursor.moveToNext()) rows.put(rowToJson(cursor))
                }
                tables.put(table, rows)
            }
            val backup = JSONObject()
                .put("format", "flowpilot-database-backup-v2")
                .put("schemaVersion", 8)
                .put("exportedAt", Date(now).toInstant().toString())
                .put("tables", tables)

            val folder = File(filesDir, "flowpilot_exports").apply { mkdirs() }
            val stamp = SimpleDateFormat("yyyy-MM-dd", Locale.ROOT).format(Date(now))
            writeAtomically(File(folder, "flowpilot-backup-$stamp.json"), backup.toString(2))
            writeAtomically(File(folder, "flowpilot-time-$stamp.csv"), timeEntriesCsv(db))
            prefs.edit().putLong("periodic_export_last_at", now).apply()
        } finally {
            db.close()
        }
    }

    private fun rowToJson(cursor: Cursor): JSONObject {
        val row = JSONObject()
        for (index in 0 until cursor.columnCount) {
            val value: Any? = when (cursor.getType(index)) {
                Cursor.FIELD_TYPE_INTEGER -> cursor.getLong(index)
                Cursor.FIELD_TYPE_FLOAT -> cursor.getDouble(index)
                Cursor.FIELD_TYPE_STRING -> cursor.getString(index)
                Cursor.FIELD_TYPE_BLOB -> Base64.encodeToString(cursor.getBlob(index), Base64.NO_WRAP)
                else -> null
            }
            row.put(cursor.getColumnName(index), value ?: JSONObject.NULL)
        }
        return row
    }

    private fun timeEntriesCsv(db: SQLiteDatabase): String {
        val output = StringBuilder("start,end,minutes,category_id,task_id,note\n")
        db.rawQuery(
            "SELECT start, end, duration_minutes, category_id, task_id, note FROM time_entries",
            null
        ).use { cursor ->
            while (cursor.moveToNext()) {
                output.append((0..5).joinToString(",") { index ->
                    if (cursor.isNull(index)) "" else csv(cursor.getString(index))
                }).append('\n')
            }
        }
        return output.toString()
    }

    private fun csv(value: String): String = "\"${value.replace("\"", "\"\"")}\""

    private fun writeAtomically(destination: File, contents: String) {
        val temp = File(destination.parentFile, "${destination.name}.tmp")
        temp.writeText(contents)
        if (destination.exists() && !destination.delete()) {
            error("Could not replace ${destination.name}")
        }
        if (!temp.renameTo(destination)) error("Could not finish ${destination.name}")
    }

    companion object {
        private const val DAY_MS = 24L * 60 * 60 * 1000
        private val TABLES = listOf(
            "areas", "goals", "projects", "milestones", "task_statuses",
            "contexts", "categories", "tags", "task_tags", "tasks",
            "recurrence_rules", "time_blocks", "schedule_templates",
            "schedule_template_blocks", "time_entries", "activity_categories",
            "category_time_goals", "pomodoro_sessions", "habits",
            "habit_completions", "routines", "routine_completions",
            "calendar_events", "reminders", "notes", "relations",
            "energy_logs", "automation_rules", "settings_table", "journal_entries"
        )
    }
}
