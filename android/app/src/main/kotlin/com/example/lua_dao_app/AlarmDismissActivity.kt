package com.example.lua_dao_app

import android.app.Activity
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.util.Log
import android.widget.Toast

class AlarmDismissActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        Log.d("AlarmDismissActivity", "=== DISMISS ACTIVITY STARTED ===")
        
        val id = intent.getIntExtra("id", 0)
        Log.d("AlarmDismissActivity", "Alarm ID: $id")
        
        // Stop service
        val stopIntent = Intent(this, AlarmRingtoneService::class.java).apply {
            action = "STOP_ALARM"
        }
        stopService(stopIntent)
        
        // Force stop without action
        stopService(Intent(this, AlarmRingtoneService::class.java))
        
        // Cancel notifications
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        notificationManager.cancel(id)
        notificationManager.cancelAll()
        
        // Show toast
        Toast.makeText(this, "Thông báo đã tắt", Toast.LENGTH_SHORT).show()
        
        Log.d("AlarmDismissActivity", "Service stopped, finishing activity")
        
        // Close this activity immediately
        finish()
    }
}
