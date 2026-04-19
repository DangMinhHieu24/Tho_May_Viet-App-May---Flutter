package com.example.lua_dao_app

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.util.Log

class AlarmRingtonePlayer(private val context: Context) {
    private var ringtone: Ringtone? = null
    
    fun play() {
        try {
            // Get default alarm sound URI
            val alarmUri: Uri? = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            
            if (alarmUri != null) {
                ringtone = RingtoneManager.getRingtone(context, alarmUri)
                
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    ringtone?.isLooping = true
                }
                
                // Set audio attributes for alarm
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    val audioAttributes = AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                    ringtone?.audioAttributes = audioAttributes
                } else {
                    @Suppress("DEPRECATION")
                    ringtone?.streamType = AudioManager.STREAM_ALARM
                }
                
                ringtone?.play()
                Log.d("AlarmRingtone", "Playing default alarm sound")
            } else {
                Log.e("AlarmRingtone", "No alarm URI found")
            }
        } catch (e: Exception) {
            Log.e("AlarmRingtone", "Error playing alarm: ${e.message}")
        }
    }
    
    fun stop() {
        try {
            ringtone?.stop()
            ringtone = null
            Log.d("AlarmRingtone", "Alarm sound stopped")
        } catch (e: Exception) {
            Log.e("AlarmRingtone", "Error stopping alarm: ${e.message}")
        }
    }
    
    fun isPlaying(): Boolean {
        return ringtone?.isPlaying ?: false
    }
}
