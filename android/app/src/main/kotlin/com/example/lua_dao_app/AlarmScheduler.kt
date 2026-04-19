package com.example.lua_dao_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import java.text.SimpleDateFormat
import java.util.*

class AlarmScheduler(private val context: Context) {
    
    fun scheduleAlarm(
        id: Int,
        title: String,
        body: String,
        priority: String,
        triggerAtMillis: Long
    ): Boolean {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        
        // Log scheduled time
        val sdf = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.getDefault())
        val scheduledTime = sdf.format(Date(triggerAtMillis))
        Log.d("AlarmScheduler", "=== SCHEDULING ALARM ===")
        Log.d("AlarmScheduler", "ID: $id")
        Log.d("AlarmScheduler", "Time: $scheduledTime")
        Log.d("AlarmScheduler", "Millis: $triggerAtMillis")
        
        // Check if we can schedule exact alarms
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val canSchedule = alarmManager.canScheduleExactAlarms()
            Log.d("AlarmScheduler", "Can schedule exact alarms: $canSchedule")
            if (!canSchedule) {
                Log.e("AlarmScheduler", "✗ Cannot schedule exact alarms - permission not granted")
                return false
            }
        }
        
        // Create intent for AlarmNotificationReceiver
        val intent = Intent(context, AlarmNotificationReceiver::class.java).apply {
            action = "com.example.lua_dao_app.ALARM_ACTION_$id"
            putExtra("title", title)
            putExtra("body", body)
            putExtra("priority", priority)
            putExtra("id", id)
        }
        
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        // Schedule exact alarm
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent
                )
                Log.d("AlarmScheduler", "✓ Alarm scheduled with setExactAndAllowWhileIdle")
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent
                )
                Log.d("AlarmScheduler", "✓ Alarm scheduled with setExact")
            }
            
            Log.d("AlarmScheduler", "✓✓✓ ALARM SCHEDULED SUCCESSFULLY ✓✓✓")
            return true
        } catch (e: Exception) {
            Log.e("AlarmScheduler", "✗✗✗ ERROR SCHEDULING ALARM ✗✗✗", e)
            return false
        }
    }
    
    fun cancelAlarm(id: Int) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AlarmNotificationReceiver::class.java).apply {
            action = "com.example.lua_dao_app.ALARM_ACTION_$id"
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        alarmManager.cancel(pendingIntent)
        pendingIntent.cancel()
        Log.d("AlarmScheduler", "Alarm cancelled for ID: $id")
    }
}
