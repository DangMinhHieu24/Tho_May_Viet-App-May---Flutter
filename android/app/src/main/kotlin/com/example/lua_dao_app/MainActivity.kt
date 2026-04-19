package com.example.lua_dao_app

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.lua_dao_app/alarm"
    private lateinit var alarmScheduler: AlarmScheduler
    private lateinit var batteryHelper: BatteryOptimizationHelper
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        alarmScheduler = AlarmScheduler(this)
        batteryHelper = BatteryOptimizationHelper(this)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleAlarm" -> {
                    val id = call.argument<Int>("id") ?: 0
                    val title = call.argument<String>("title") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    val priority = call.argument<String>("priority") ?: ""
                    val triggerAtMillis = call.argument<Long>("triggerAtMillis") ?: 0L
                    
                    // Request battery optimization exemption if needed
                    if (!batteryHelper.isIgnoringBatteryOptimizations()) {
                        android.util.Log.w("MainActivity", "App is not whitelisted from battery optimization")
                        batteryHelper.requestIgnoreBatteryOptimizations()
                    }
                    
                    // Check and request full-screen intent permission (Android 14+)
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                        val notificationManager = getSystemService(android.app.NotificationManager::class.java)
                        if (!notificationManager.canUseFullScreenIntent()) {
                            android.util.Log.w("MainActivity", "Full-screen intent permission not granted")
                            val intent = android.content.Intent(android.provider.Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
                            intent.data = android.net.Uri.parse("package:$packageName")
                            startActivity(intent)
                        }
                    }
                    
                    android.util.Log.d("MainActivity", "Scheduling alarm ID: $id at $triggerAtMillis")
                    val success = alarmScheduler.scheduleAlarm(id, title, body, priority, triggerAtMillis)
                    if (success) {
                        result.success(true)
                    } else {
                        result.error("SCHEDULE_FAILED", "Cannot schedule alarm - check permissions", null)
                    }
                }
                "cancelAlarm" -> {
                    val id = call.argument<Int>("id") ?: 0
                    alarmScheduler.cancelAlarm(id)
                    result.success(null)
                }
                "checkBatteryOptimization" -> {
                    val isIgnoring = batteryHelper.isIgnoringBatteryOptimizations()
                    result.success(isIgnoring)
                }
                "requestBatteryOptimization" -> {
                    batteryHelper.requestIgnoreBatteryOptimizations()
                    result.success(null)
                }
                "checkFullScreenIntentPermission" -> {
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                        val notificationManager = getSystemService(android.app.NotificationManager::class.java)
                        result.success(notificationManager.canUseFullScreenIntent())
                    } else {
                        result.success(true)
                    }
                }
                "requestFullScreenIntentPermission" -> {
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                        val intent = android.content.Intent(android.provider.Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
                        intent.data = android.net.Uri.parse("package:$packageName")
                        startActivity(intent)
                    }
                    result.success(null)
                }
                "launchAlarmActivity" -> {
                    val title = call.argument<String>("title") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    val priority = call.argument<String>("priority") ?: ""
                    
                    val intent = Intent(this, AlarmActivity::class.java).apply {
                        putExtra("title", title)
                        putExtra("body", body)
                        putExtra("priority", priority)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    }
                    startActivity(intent)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
