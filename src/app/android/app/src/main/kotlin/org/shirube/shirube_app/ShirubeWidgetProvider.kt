package org.shirube.shirube_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class ShirubeWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            updateSingleWidget(context, appWidgetManager, widgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "shirube_widget_prefs"
        const val EXTRA_ROUTE = "shirube_route"

        fun updateAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, ShirubeWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            for (id in ids) {
                updateSingleWidget(context, manager, id)
            }
        }

        private fun updateSingleWidget(
            context: Context,
            manager: AppWidgetManager,
            widgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val streakLabel = prefs.getString("streakLabel", "0d") ?: "0d"
            val dueLabel = prefs.getString("dueLabel", "Prática diária pronta") ?: ""
            val ctaLabel = prefs.getString("ctaLabel", "Revisar agora") ?: "Revisar agora"

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(EXTRA_ROUTE, "review")
            }
            val pending = PendingIntent.getActivity(
                context,
                4582,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val views = RemoteViews(context.packageName, R.layout.shirube_widget).apply {
                setTextViewText(R.id.shirube_widget_streak, "🔥 $streakLabel")
                setTextViewText(R.id.shirube_widget_due, dueLabel)
                setTextViewText(R.id.shirube_widget_cta, ctaLabel)
                setOnClickPendingIntent(R.id.shirube_widget_root, pending)
                setOnClickPendingIntent(R.id.shirube_widget_cta, pending)
            }
            manager.updateAppWidget(widgetId, views)
        }
    }
}
