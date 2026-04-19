package com.example.lua_dao_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat

class AlarmNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d("AlarmReceiver", "=== ALARM TRIGGERED ===")
        
        val title = intent.getStringExtra("title") ?: ""
        val body = intent.getStringExtra("body") ?: ""
        val priority = intent.getStringExtra("priority") ?: ""
        val id = intent.getIntExtra("id", 0)
        
        Log.d("AlarmReceiver", "Title: $title")
        Log.d("AlarmReceiver", "Body: $body")
        Log.d("AlarmReceiver", "Priority: $priority")
        Log.d("AlarmReceiver", "ID: $id")
        
        // Create notification channel for Android O+
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "alarm_channel",
                "Alarm Notifications",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Full screen alarm notifications"
                setBypassDnd(true)
                enableVibration(true)
                enableLights(true)
            }
            notificationManager.createNotificationChannel(channel)
        }
        
        // Create intent for AlarmActivity
        val alarmIntent = Intent(context, AlarmActivity::class.java).apply {
            putExtra("title", title)
            putExtra("body", body)
            putExtra("priority", priority)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
            addFlags(Intent.FLAG_ACTIVITY_NO_USER_ACTION)
        }
        
        val pendingIntent = PendingIntent.getActivity(
            context,
            id,
            alarmIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        // Build full-screen notification
        val notification = NotificationCompat.Builder(context, "alarm_channel")
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setFullScreenIntent(pendingIntent, true)
            .setAutoCancel(true)
            .setOngoing(true)
            .setVibrate(longArrayOf(0, 500, 200, 500))
            .build()
        
        try {
            notificationManager.notify(id, notification)
            Log.d("AlarmReceiver", "Full-screen notification posted successfully")
            
            // Also try to launch activity directly as backup
            context.startActivity(alarmIntent)
            Log.d("AlarmReceiver", "AlarmActivity launched directly as backup")
        } catch (e: Exception) {
            Log.e("AlarmReceiver", "Error launching alarm: ${e.message}", e)
        }
    }
}
