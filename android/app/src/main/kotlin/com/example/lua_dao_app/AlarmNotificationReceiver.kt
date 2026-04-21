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
    companion object {
        private val activeAlarms = mutableSetOf<Int>()
    }
    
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
        
        // Track active alarm
        activeAlarms.add(id)
        
        // Start ringtone and vibration immediately
        val ringtoneIntent = Intent(context, AlarmRingtoneService::class.java).apply {
            action = "START_ALARM"
            putExtra("id", id)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(ringtoneIntent)
        } else {
            context.startService(ringtoneIntent)
        }
        
        // Create notification channel
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "alarm_channel",
                "Alarm Notifications",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Full screen alarm notifications"
                setBypassDnd(true)
                enableVibration(false) // We handle vibration ourselves
                enableLights(true)
                setSound(null, null) // We handle sound ourselves
            }
            notificationManager.createNotificationChannel(channel)
        }
        
        // Create intent for opening full-screen alarm
        val alarmIntent = Intent(context, AlarmActivity::class.java).apply {
            putExtra("title", title)
            putExtra("body", body)
            putExtra("priority", priority)
            putExtra("id", id)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
            addFlags(Intent.FLAG_ACTIVITY_NO_USER_ACTION)
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        
        val openPendingIntent = PendingIntent.getActivity(
            context,
            id,
            alarmIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        // Create dismiss intent for TAP (use Activity)
        val tapDismissIntent = Intent(context, AlarmDismissActivity::class.java).apply {
            putExtra("id", id)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TASK)
        }
        
        val tapDismissPendingIntent = PendingIntent.getActivity(
            context,
            id + 10000,
            tapDismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        // Create dismiss intent for SWIPE (use BroadcastReceiver)
        val swipeDismissIntent = Intent(context, AlarmDismissReceiver::class.java).apply {
            action = "com.example.lua_dao_app.DISMISS_ALARM"
            putExtra("id", id)
        }
        
        val swipeDismissPendingIntent = PendingIntent.getBroadcast(
            context,
            id + 20000,
            swipeDismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        // Build notification popup
        val notification = NotificationCompat.Builder(context, "alarm_channel")
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("🔔 $title")
            .setContentText("👆 Nhấn hoặc gạt để TẮT")
            .setSubText(priority)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setFullScreenIntent(openPendingIntent, true)
            .setContentIntent(tapDismissPendingIntent) // TAP = Activity
            .setDeleteIntent(swipeDismissPendingIntent) // SWIPE = BroadcastReceiver
            .setAutoCancel(false)
            .setOngoing(false) // Allow swipe
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setStyle(NotificationCompat.BigTextStyle()
                .bigText("$body\n\n👆 Nhấn hoặc gạt bỏ để tắt")
                .setBigContentTitle("🔔 $title"))
            .build()
        
        try {
            notificationManager.notify(id, notification)
            Log.d("AlarmReceiver", "Notification posted")
            
            // Launch full-screen alarm
            context.startActivity(alarmIntent)
            Log.d("AlarmReceiver", "AlarmActivity launched")
        } catch (e: Exception) {
            Log.e("AlarmReceiver", "Error launching alarm: ${e.message}", e)
        }
    }
}
