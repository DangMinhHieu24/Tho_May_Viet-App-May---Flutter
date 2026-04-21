package com.example.lua_dao_app

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import android.widget.Toast

class AlarmDismissReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d("AlarmDismissReceiver", "===========================================")
        Log.d("AlarmDismissReceiver", "=== DISMISS RECEIVER TRIGGERED ===")
        Log.d("AlarmDismissReceiver", "Action: ${intent.action}")
        Log.d("AlarmDismissReceiver", "===========================================")
        
        val id = intent.getIntExtra("id", 0)
        Log.d("AlarmDismissReceiver", "Alarm ID: $id")
        
        try {
            // METHOD 1: Stop service with STOP_ALARM action
            val stopIntent = Intent(context, AlarmRingtoneService::class.java).apply {
                action = "STOP_ALARM"
            }
            context.stopService(stopIntent)
            Log.d("AlarmDismissReceiver", "✓ Stop service with action sent")
            
            // METHOD 2: Force stop service directly
            val forceStopIntent = Intent(context, AlarmRingtoneService::class.java)
            context.stopService(forceStopIntent)
            Log.d("AlarmDismissReceiver", "✓ Force stop service sent")
            
            // METHOD 3: Cancel all notifications
            val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.cancel(id)
            notificationManager.cancelAll()
            Log.d("AlarmDismissReceiver", "✓ All notifications cancelled")
            
            // Show confirmation toast
            Toast.makeText(context, "Thông báo đã tắt", Toast.LENGTH_SHORT).show()
            
            Log.d("AlarmDismissReceiver", "=== DISMISS COMPLETED SUCCESSFULLY ===")
        } catch (e: Exception) {
            Log.e("AlarmDismissReceiver", "ERROR: ${e.message}", e)
            
            // Emergency fallback - try one more time
            try {
                context.stopService(Intent(context, AlarmRingtoneService::class.java))
            } catch (e2: Exception) {
                Log.e("AlarmDismissReceiver", "Emergency stop failed: ${e2.message}")
            }
        }
    }
}
