package com.example.lua_dao_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log
import androidx.core.app.NotificationCompat

class AlarmRingtoneService : Service() {
    private var ringtonePlayer: AlarmRingtonePlayer? = null
    private var vibrator: Vibrator? = null
    private var isVibrating = false
    
    override fun onCreate() {
        super.onCreate()
        Log.d("AlarmRingtoneService", "Service created")
        vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d("AlarmRingtoneService", "=== onStartCommand ===")
        Log.d("AlarmRingtoneService", "Action: ${intent?.action}")
        
        when (intent?.action) {
            "START_ALARM" -> {
                val id = intent.getIntExtra("id", 0)
                Log.d("AlarmRingtoneService", "Starting alarm $id")
                startForeground(id, createForegroundNotification())
                startRingtoneAndVibration()
            }
            "STOP_ALARM" -> {
                Log.d("AlarmRingtoneService", "!!! STOP_ALARM received !!!")
                stopRingtoneAndVibration()
                stopForeground(true)
                stopSelf()
                Log.d("AlarmRingtoneService", "Service stopped")
            }
            else -> {
                // No action or null action = stop service
                Log.d("AlarmRingtoneService", "No action - stopping service")
                stopRingtoneAndVibration()
                stopForeground(true)
                stopSelf()
            }
        }
        
        return START_NOT_STICKY
    }
    
    private fun createForegroundNotification(): Notification {
        // Create notification channel for foreground service
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "alarm_ringtone_service",
                "Alarm Ringtone Service",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Keeps alarm ringtone playing"
                setSound(null, null)
            }
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
        
        // Create dismiss intent for TAP (use Activity)
        val tapDismissIntent = Intent(this, AlarmDismissActivity::class.java).apply {
            putExtra("id", 0)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TASK)
        }
        
        val tapDismissPendingIntent = PendingIntent.getActivity(
            this,
            99999,
            tapDismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        // Create dismiss intent for SWIPE (use BroadcastReceiver)
        val swipeDismissIntent = Intent(this, AlarmDismissReceiver::class.java).apply {
            action = "com.example.lua_dao_app.DISMISS_ALARM"
            putExtra("id", 0)
        }
        
        val swipeDismissPendingIntent = PendingIntent.getBroadcast(
            this,
            88888,
            swipeDismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        return NotificationCompat.Builder(this, "alarm_ringtone_service")
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("🔔 Thông báo đang reo")
            .setContentText("👆 Nhấn hoặc gạt để TẮT")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setContentIntent(tapDismissPendingIntent) // TAP = Activity
            .setDeleteIntent(swipeDismissPendingIntent) // SWIPE = BroadcastReceiver
            .setAutoCancel(false)
            .setOngoing(false) // Allow swipe
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .build()
    }
    
    private fun startRingtoneAndVibration() {
        Log.d("AlarmRingtoneService", "Starting ringtone and vibration")
        
        // Start ringtone
        if (ringtonePlayer == null) {
            ringtonePlayer = AlarmRingtonePlayer(this)
        }
        ringtonePlayer?.play()
        
        // Start vibration pattern
        if (!isVibrating && vibrator?.hasVibrator() == true) {
            isVibrating = true
            val pattern = longArrayOf(0, 500, 200, 500, 200, 500, 1000) // Vibrate pattern
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator?.vibrate(
                    VibrationEffect.createWaveform(pattern, 0) // 0 = repeat from start
                )
            } else {
                @Suppress("DEPRECATION")
                vibrator?.vibrate(pattern, 0)
            }
            Log.d("AlarmRingtoneService", "Vibration started")
        }
    }
    
    private fun stopRingtoneAndVibration() {
        Log.d("AlarmRingtoneService", "!!! STOPPING RINGTONE AND VIBRATION !!!")
        
        // Stop ringtone
        try {
            ringtonePlayer?.stop()
            ringtonePlayer = null
            Log.d("AlarmRingtoneService", "✓ Ringtone stopped")
        } catch (e: Exception) {
            Log.e("AlarmRingtoneService", "Error stopping ringtone: ${e.message}")
        }
        
        // Stop vibration
        try {
            if (isVibrating) {
                vibrator?.cancel()
                isVibrating = false
                Log.d("AlarmRingtoneService", "✓ Vibration stopped")
            }
        } catch (e: Exception) {
            Log.e("AlarmRingtoneService", "Error stopping vibration: ${e.message}")
        }
        
        Log.d("AlarmRingtoneService", "=== ALL STOPPED ===")
    }
    
    override fun onDestroy() {
        super.onDestroy()
        Log.d("AlarmRingtoneService", "Service destroyed")
        stopRingtoneAndVibration()
    }
    
    override fun onBind(intent: Intent?): IBinder? {
        return null
    }
}
