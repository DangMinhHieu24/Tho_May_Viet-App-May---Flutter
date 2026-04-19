package com.example.lua_dao_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class AlarmBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            Log.d("AlarmBootReceiver", "Device booted, alarms will be restored by system")
            // AlarmManager automatically restores alarms after reboot on Android 12+
            // For older versions, alarms need to be rescheduled from Hive database
            // This is handled by the app when it starts
        }
    }
}
