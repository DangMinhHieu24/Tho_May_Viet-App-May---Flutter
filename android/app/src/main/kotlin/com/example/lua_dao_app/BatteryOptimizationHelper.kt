package com.example.lua_dao_app

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.util.Log

class BatteryOptimizationHelper(private val context: Context) {
    
    fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val powerManager = context.getSystemService(Context.POWER_SERVICE) as PowerManager
            val packageName = context.packageName
            val isIgnoring = powerManager.isIgnoringBatteryOptimizations(packageName)
            Log.d("BatteryOptimization", "Is ignoring battery optimizations: $isIgnoring")
            return isIgnoring
        }
        return true
    }
    
    fun requestIgnoreBatteryOptimizations() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                    data = Uri.parse("package:${context.packageName}")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(intent)
                Log.d("BatteryOptimization", "Requesting ignore battery optimizations")
            } catch (e: Exception) {
                Log.e("BatteryOptimization", "Error requesting battery optimization: ${e.message}")
                // Fallback to settings page
                openBatteryOptimizationSettings()
            }
        }
    }
    
    fun openBatteryOptimizationSettings() {
        try {
            val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            Log.d("BatteryOptimization", "Opening battery optimization settings")
        } catch (e: Exception) {
            Log.e("BatteryOptimization", "Error opening settings: ${e.message}")
        }
    }
}
