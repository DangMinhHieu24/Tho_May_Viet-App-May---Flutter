package com.example.lua_dao_app

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.ObjectAnimator
import android.animation.ValueAnimator
import android.app.Activity
import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.animation.AccelerateDecelerateInterpolator
import android.view.animation.DecelerateInterpolator
import android.widget.FrameLayout
import android.widget.TextView
import java.text.SimpleDateFormat
import java.util.*

class AlarmActivity : Activity() {
    private lateinit var slideButton: FrameLayout
    private lateinit var slideProgress: View
    private lateinit var slideTrack: FrameLayout
    
    private var isDragging = false
    private var startX = 0f
    private var currentX = 0f
    private var maxSlide = 0f
    private val dismissThreshold = 0.8f // 80% to dismiss
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Setup window flags for showing over lockscreen
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            keyguardManager.requestDismissKeyguard(this, null)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
            )
        }
        
        setContentView(R.layout.activity_alarm)
        
        // Get alarm data from intent
        val title = intent.getStringExtra("title") ?: "Nhắc nhở"
        val body = intent.getStringExtra("body") ?: ""
        val priority = intent.getStringExtra("priority") ?: ""
        
        Log.d("AlarmActivity", "Showing alarm: $title - $body")
        
        // Update UI
        findViewById<TextView>(R.id.messageTitle).text = title
        findViewById<TextView>(R.id.messageBody).text = body
        findViewById<TextView>(R.id.priorityBadge).text = priority
        
        // Update time
        updateTime()
        
        // Setup slide to dismiss
        setupSlideToDissmiss()
        
        // Start animations
        startAnimations()
    }
    
    private fun updateTime() {
        val timeDisplay = findViewById<TextView>(R.id.timeDisplay)
        val sdf = SimpleDateFormat("HH:mm", Locale.getDefault())
        timeDisplay.text = sdf.format(Date())
    }
    
    private fun setupSlideToDissmiss() {
        slideButton = findViewById(R.id.slideButton)
        slideProgress = findViewById(R.id.slideProgress)
        slideTrack = findViewById(R.id.slideTrack)
        
        // Wait for layout to calculate maxSlide
        slideTrack.post {
            maxSlide = (slideTrack.width - slideButton.width - 8).toFloat() // 8dp padding
            Log.d("AlarmActivity", "Max slide distance: $maxSlide")
        }
        
        slideButton.setOnTouchListener { view, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    handleTouchStart(event)
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    handleTouchMove(event)
                    true
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    handleTouchEnd()
                    true
                }
                else -> false
            }
        }
    }
    
    private fun handleTouchStart(event: MotionEvent) {
        isDragging = true
        startX = event.rawX
        currentX = slideButton.x - 4 // Subtract initial padding
        
        // Scale up animation
        slideButton.animate()
            .scaleX(1.1f)
            .scaleY(1.1f)
            .setDuration(150)
            .setInterpolator(DecelerateInterpolator())
            .start()
        
        Log.d("AlarmActivity", "Touch started at: $startX")
    }
    
    private fun handleTouchMove(event: MotionEvent) {
        if (!isDragging) return
        
        val deltaX = event.rawX - startX
        var newX = currentX + deltaX
        
        // Constrain within bounds
        newX = newX.coerceIn(0f, maxSlide)
        
        // Update button position
        slideButton.x = newX + 4 // Add padding back
        
        // Update progress bar
        val progress = (newX / maxSlide).coerceIn(0f, 1f)
        val progressWidth = (slideTrack.width * progress).toInt()
        val layoutParams = slideProgress.layoutParams
        layoutParams.width = progressWidth
        slideProgress.layoutParams = layoutParams
        
        Log.d("AlarmActivity", "Sliding: newX=$newX, progress=$progress")
    }
    
    private fun handleTouchEnd() {
        if (!isDragging) return
        
        isDragging = false
        
        // Scale back animation
        slideButton.animate()
            .scaleX(1f)
            .scaleY(1f)
            .setDuration(150)
            .setInterpolator(DecelerateInterpolator())
            .start()
        
        val currentLeft = slideButton.x - 4
        val progress = currentLeft / maxSlide
        
        Log.d("AlarmActivity", "Touch ended: progress=$progress, threshold=$dismissThreshold")
        
        if (progress >= dismissThreshold) {
            // Dismiss alarm
            dismissAlarm()
        } else {
            // Bounce back
            bounceBack()
        }
    }
    
    private fun dismissAlarm() {
        Log.d("AlarmActivity", "Dismissing alarm")
        
        // IMPORTANT: Stop ringtone FIRST before any animation
        stopRingtone()
        
        // Cancel notification
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as android.app.NotificationManager
        val id = intent.getIntExtra("id", 0)
        notificationManager.cancel(id)
        
        // Animate button to end
        val animator = ObjectAnimator.ofFloat(slideButton, "x", slideButton.x, maxSlide + 4)
        animator.duration = 200
        animator.interpolator = DecelerateInterpolator()
        animator.start()
        
        // Animate progress to 100%
        val progressAnimator = ValueAnimator.ofInt(slideProgress.width, slideTrack.width)
        progressAnimator.duration = 200
        progressAnimator.addUpdateListener { animation ->
            val layoutParams = slideProgress.layoutParams
            layoutParams.width = animation.animatedValue as Int
            slideProgress.layoutParams = layoutParams
        }
        progressAnimator.start()
        
        // Fade out and finish
        window.decorView.animate()
            .alpha(0f)
            .setDuration(300)
            .setStartDelay(200)
            .setListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) {
                    finish()
                }
            })
            .start()
    }
    
    private fun bounceBack() {
        Log.d("AlarmActivity", "Bouncing back")
        
        // Animate button back to start
        val animator = ObjectAnimator.ofFloat(slideButton, "x", slideButton.x, 4f)
        animator.duration = 300
        animator.interpolator = AccelerateDecelerateInterpolator()
        animator.start()
        
        // Animate progress back to 0
        val progressAnimator = ValueAnimator.ofInt(slideProgress.width, 0)
        progressAnimator.duration = 300
        progressAnimator.addUpdateListener { animation ->
            val layoutParams = slideProgress.layoutParams
            layoutParams.width = animation.animatedValue as Int
            slideProgress.layoutParams = layoutParams
        }
        progressAnimator.start()
    }
    
    private fun stopRingtone() {
        // Stop the ringtone service
        val serviceIntent = Intent(this, AlarmRingtoneService::class.java).apply {
            action = "STOP_ALARM"
        }
        stopService(serviceIntent)
        Log.d("AlarmActivity", "Ringtone stopped")
    }
    
    private fun startAnimations() {
        // Glow pulse animations
        val glowOuter = findViewById<View>(R.id.glowOuter)
        val glowMiddle = findViewById<View>(R.id.glowMiddle)
        val glowInner = findViewById<View>(R.id.glowInner)
        
        animateGlow(glowOuter, 3000, 0)
        animateGlow(glowMiddle, 3000, 300)
        animateGlow(glowInner, 3000, 600)
        
        // Icon pulse animation
        val iconCircle = findViewById<View>(R.id.iconCircle)
        animateIconPulse(iconCircle)
        
        // Bell ring animation
        val bellIcon = findViewById<View>(R.id.bellIcon)
        animateBellRing(bellIcon)
        
        // Arrow slide animation
        val slideArrow = findViewById<View>(R.id.slideArrow)
        animateArrowSlide(slideArrow)
    }
    
    private fun animateGlow(view: View, duration: Long, delay: Long) {
        val scaleX = ObjectAnimator.ofFloat(view, "scaleX", 1f, 1.1f, 1f)
        val scaleY = ObjectAnimator.ofFloat(view, "scaleY", 1f, 1.1f, 1f)
        val alpha = ObjectAnimator.ofFloat(view, "alpha", 0.4f, 0.6f, 0.4f)
        
        scaleX.duration = duration
        scaleY.duration = duration
        alpha.duration = duration
        
        scaleX.startDelay = delay
        scaleY.startDelay = delay
        alpha.startDelay = delay
        
        scaleX.repeatCount = ValueAnimator.INFINITE
        scaleY.repeatCount = ValueAnimator.INFINITE
        alpha.repeatCount = ValueAnimator.INFINITE
        
        scaleX.start()
        scaleY.start()
        alpha.start()
    }
    
    private fun animateIconPulse(view: View) {
        val scaleX = ObjectAnimator.ofFloat(view, "scaleX", 1f, 1.05f, 1f)
        val scaleY = ObjectAnimator.ofFloat(view, "scaleY", 1f, 1.05f, 1f)
        
        scaleX.duration = 2200
        scaleY.duration = 2200
        
        scaleX.repeatCount = ValueAnimator.INFINITE
        scaleY.repeatCount = ValueAnimator.INFINITE
        
        scaleX.start()
        scaleY.start()
    }
    
    private fun animateBellRing(view: View) {
        val rotation = ObjectAnimator.ofFloat(
            view, "rotation",
            0f, -15f, 15f, -12f, 12f, -8f, 8f, -4f, 4f, 0f
        )
        rotation.duration = 3000
        rotation.repeatCount = ValueAnimator.INFINITE
        rotation.start()
    }
    
    private fun animateArrowSlide(view: View) {
        val translationX = ObjectAnimator.ofFloat(view, "translationX", 0f, 4f, 0f)
        translationX.duration = 1500
        translationX.repeatCount = ValueAnimator.INFINITE
        translationX.start()
    }
    
    override fun onDestroy() {
        super.onDestroy()
        Log.d("AlarmActivity", "Activity destroyed - stopping ringtone")
        stopRingtone()
        
        // Also cancel notification
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val id = intent.getIntExtra("id", 0)
        notificationManager.cancel(id)
        
        Log.d("AlarmActivity", "Activity destroyed")
    }
}
