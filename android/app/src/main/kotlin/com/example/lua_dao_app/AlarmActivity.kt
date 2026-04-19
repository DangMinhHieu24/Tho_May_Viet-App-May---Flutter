package com.example.lua_dao_app

import android.animation.ObjectAnimator
import android.animation.ValueAnimator
import android.app.Activity
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.animation.AccelerateDecelerateInterpolator
import android.widget.ImageView
import android.widget.TextView
import java.text.SimpleDateFormat
import java.util.*
import kotlin.math.abs

class AlarmActivity : Activity() {
    
    private lateinit var ringtonePlayer: AlarmRingtonePlayer
    private lateinit var vibrator: Vibrator
    private lateinit var gestureDetector: GestureDetector
    private val animators = mutableListOf<ObjectAnimator>()
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_alarm)
        
        // Show on lock screen and turn screen on
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }
        
        // Keep screen on
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        
        // Get alarm data from intent
        val title = intent.getStringExtra("title") ?: "Nhắc nhở"
        val body = intent.getStringExtra("body") ?: ""
        val priority = intent.getStringExtra("priority") ?: "Nhắc việc"
        
        android.util.Log.d("AlarmActivity", "Displaying alarm - Title: $title, Body: $body, Priority: $priority")
        
        // Set UI content
        findViewById<TextView>(R.id.priorityBadge).text = priority.uppercase()
        findViewById<TextView>(R.id.messageText).text = body
        
        // Update date
        updateDate()
        
        // Start all animations (matching HTML exactly)
        startGlowAnimations()
        startBellAnimations()
        startSwipeAnimation()
        startProgressAnimation()
        
        // Setup swipe up gesture
        gestureDetector = GestureDetector(this, SwipeUpGestureListener())
        
        // Start ringtone and vibration
        ringtonePlayer = AlarmRingtonePlayer(this)
        ringtonePlayer.play()
        
        vibrator = getSystemService(VIBRATOR_SERVICE) as Vibrator
        startVibration()
    }
    
    private fun updateDate() {
        val dateTextView = findViewById<TextView>(R.id.currentDate)
        val calendar = Calendar.getInstance()
        val dayOfWeek = when (calendar.get(Calendar.DAY_OF_WEEK)) {
            Calendar.SUNDAY -> "Chủ Nhật"
            Calendar.MONDAY -> "Thứ Hai"
            Calendar.TUESDAY -> "Thứ Ba"
            Calendar.WEDNESDAY -> "Thứ Tư"
            Calendar.THURSDAY -> "Thứ Năm"
            Calendar.FRIDAY -> "Thứ Sáu"
            Calendar.SATURDAY -> "Thứ Bảy"
            else -> ""
        }
        val day = calendar.get(Calendar.DAY_OF_MONTH)
        val month = calendar.get(Calendar.MONTH) + 1
        dateTextView.text = "$dayOfWeek, $day Tháng $month"
    }
    
    override fun onTouchEvent(event: MotionEvent): Boolean {
        return gestureDetector.onTouchEvent(event) || super.onTouchEvent(event)
    }
    
    // Glow animations (matching HTML glowPulse1, glowPulse2, glowPulse3)
    private fun startGlowAnimations() {
        val glowOuter = findViewById<View>(R.id.glowOuter)
        val glowMiddle = findViewById<View>(R.id.glowMiddle)
        val glowInner = findViewById<View>(R.id.glowInner)
        
        // Outer glow: 0-100% scale(1) opacity(0.25), 50% scale(1.2) opacity(0.4)
        val outerScaleX = ObjectAnimator.ofFloat(glowOuter, "scaleX", 1f, 1.2f, 1f)
        val outerScaleY = ObjectAnimator.ofFloat(glowOuter, "scaleY", 1f, 1.2f, 1f)
        val outerAlpha = ObjectAnimator.ofFloat(glowOuter, "alpha", 0.25f, 0.4f, 0.25f)
        outerScaleX.duration = 3000
        outerScaleY.duration = 3000
        outerAlpha.duration = 3000
        outerScaleX.repeatCount = ObjectAnimator.INFINITE
        outerScaleY.repeatCount = ObjectAnimator.INFINITE
        outerAlpha.repeatCount = ObjectAnimator.INFINITE
        outerScaleX.interpolator = AccelerateDecelerateInterpolator()
        outerScaleY.interpolator = AccelerateDecelerateInterpolator()
        outerAlpha.interpolator = AccelerateDecelerateInterpolator()
        
        // Middle glow: 0-100% scale(1) opacity(0.4), 50% scale(1.15) opacity(0.55)
        val middleScaleX = ObjectAnimator.ofFloat(glowMiddle, "scaleX", 1f, 1.15f, 1f)
        val middleScaleY = ObjectAnimator.ofFloat(glowMiddle, "scaleY", 1f, 1.15f, 1f)
        val middleAlpha = ObjectAnimator.ofFloat(glowMiddle, "alpha", 0.4f, 0.55f, 0.4f)
        middleScaleX.duration = 3000
        middleScaleY.duration = 3000
        middleAlpha.duration = 3000
        middleScaleX.repeatCount = ObjectAnimator.INFINITE
        middleScaleY.repeatCount = ObjectAnimator.INFINITE
        middleAlpha.repeatCount = ObjectAnimator.INFINITE
        middleScaleX.interpolator = AccelerateDecelerateInterpolator()
        middleScaleY.interpolator = AccelerateDecelerateInterpolator()
        middleAlpha.interpolator = AccelerateDecelerateInterpolator()
        
        // Inner glow: 0-100% scale(1) opacity(0.55), 50% scale(1.1) opacity(0.7)
        val innerScaleX = ObjectAnimator.ofFloat(glowInner, "scaleX", 1f, 1.1f, 1f)
        val innerScaleY = ObjectAnimator.ofFloat(glowInner, "scaleY", 1f, 1.1f, 1f)
        val innerAlpha = ObjectAnimator.ofFloat(glowInner, "alpha", 0.55f, 0.7f, 0.55f)
        innerScaleX.duration = 3000
        innerScaleY.duration = 3000
        innerAlpha.duration = 3000
        innerScaleX.repeatCount = ObjectAnimator.INFINITE
        innerScaleY.repeatCount = ObjectAnimator.INFINITE
        innerAlpha.repeatCount = ObjectAnimator.INFINITE
        innerScaleX.interpolator = AccelerateDecelerateInterpolator()
        innerScaleY.interpolator = AccelerateDecelerateInterpolator()
        innerAlpha.interpolator = AccelerateDecelerateInterpolator()
        
        animators.addAll(listOf(outerScaleX, outerScaleY, outerAlpha, 
                                middleScaleX, middleScaleY, middleAlpha,
                                innerScaleX, innerScaleY, innerAlpha))
        
        animators.forEach { it.start() }
    }
    
    // Bell animations (matching HTML bellRing + iconPulse)
    private fun startBellAnimations() {
        val bellIcon = findViewById<ImageView>(R.id.bellIcon)
        
        // Bell ring animation: complex rotation sequence
        val rotateAnimator = ObjectAnimator.ofFloat(
            bellIcon, "rotation",
            0f, -15f, 15f, -12f, 12f, -8f, 8f, -4f, 4f, 0f, 0f, 0f, 0f, 0f, 0f
        )
        rotateAnimator.duration = 3000
        rotateAnimator.repeatCount = ObjectAnimator.INFINITE
        rotateAnimator.interpolator = AccelerateDecelerateInterpolator()
        
        // Icon pulse: scale 1 -> 1.05 -> 1
        val scaleX = ObjectAnimator.ofFloat(bellIcon, "scaleX", 1f, 1.05f, 1f)
        val scaleY = ObjectAnimator.ofFloat(bellIcon, "scaleY", 1f, 1.05f, 1f)
        scaleX.duration = 2200
        scaleY.duration = 2200
        scaleX.repeatCount = ObjectAnimator.INFINITE
        scaleY.repeatCount = ObjectAnimator.INFINITE
        scaleX.interpolator = AccelerateDecelerateInterpolator()
        scaleY.interpolator = AccelerateDecelerateInterpolator()
        
        animators.addAll(listOf(rotateAnimator, scaleX, scaleY))
        animators.forEach { it.start() }
    }
    
    // Swipe animation (matching HTML swipeFloat)
    private fun startSwipeAnimation() {
        val swipeIndicator = findViewById<View>(R.id.swipeIndicator)
        
        // Float up and down: 0 -> -28px -> 0
        val translateY = ObjectAnimator.ofFloat(swipeIndicator, "translationY", 0f, -28f, 0f)
        translateY.duration = 2800
        translateY.repeatCount = ObjectAnimator.INFINITE
        translateY.interpolator = AccelerateDecelerateInterpolator()
        
        animators.add(translateY)
        translateY.start()
    }
    
    // Progress animation (matching HTML progressPulse)
    private fun startProgressAnimation() {
        val progressFill = findViewById<View>(R.id.progressFill)
        val progressBar = progressFill.parent as View
        
        // Width: 0% -> 60% -> 0%, opacity: 0.7 -> 1 -> 0.7
        val animator = ValueAnimator.ofFloat(0f, 0.6f, 0f)
        animator.duration = 2800
        animator.repeatCount = ValueAnimator.INFINITE
        animator.interpolator = AccelerateDecelerateInterpolator()
        animator.addUpdateListener { animation ->
            val value = animation.animatedValue as Float
            val newWidth = (progressBar.width * value).toInt()
            val layoutParams = progressFill.layoutParams
            layoutParams.width = newWidth
            progressFill.layoutParams = layoutParams
            
            // Opacity animation
            val opacity = if (value <= 0.3f) {
                0.7f + (value / 0.3f) * 0.3f  // 0.7 -> 1
            } else {
                1f - ((value - 0.3f) / 0.3f) * 0.3f  // 1 -> 0.7
            }
            progressFill.alpha = opacity
        }
        animator.start()
    }
    
    private fun startVibration() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val pattern = longArrayOf(0, 500, 200, 500, 200, 500)
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0))
        } else {
            @Suppress("DEPRECATION")
            val pattern = longArrayOf(0, 500, 200, 500, 200, 500)
            vibrator.vibrate(pattern, 0)
        }
    }
    
    private fun dismissAlarm() {
        // Stop all animations
        animators.forEach { it.cancel() }
        animators.clear()
        
        ringtonePlayer.stop()
        vibrator.cancel()
        finish()
    }
    
    override fun onDestroy() {
        super.onDestroy()
        animators.forEach { it.cancel() }
        animators.clear()
        ringtonePlayer.stop()
        vibrator.cancel()
    }
    
    inner class SwipeUpGestureListener : GestureDetector.SimpleOnGestureListener() {
        private val SWIPE_THRESHOLD = 100
        private val SWIPE_VELOCITY_THRESHOLD = 100
        
        override fun onFling(
            e1: MotionEvent?,
            e2: MotionEvent,
            velocityX: Float,
            velocityY: Float
        ): Boolean {
            if (e1 == null) return false
            
            val diffY = e2.y - e1.y
            val diffX = e2.x - e1.x
            
            if (abs(diffY) > abs(diffX)) {
                if (abs(diffY) > SWIPE_THRESHOLD && abs(velocityY) > SWIPE_VELOCITY_THRESHOLD) {
                    if (diffY < 0) {
                        // Swipe up detected
                        android.util.Log.d("AlarmActivity", "Swipe up detected - dismissing alarm")
                        dismissAlarm()
                        return true
                    }
                }
            }
            return false
        }
    }
}
