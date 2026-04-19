import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';
import 'package:core/core.dart';

class AlarmScreen extends StatefulWidget {
  const AlarmScreen({super.key});

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen> with TickerProviderStateMixin {
  static const platform = MethodChannel('com.example.lua_dao_app/alarm');
  
  late AnimationController _pulseController;
  late AnimationController _slideController;
  
  String _title = '';
  String _body = '';
  String _priority = '';
  bool _isLoading = true;
  double _dragOffset = 0.0;
  
  @override
  void initState() {
    super.initState();
    
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    
    _loadAlarmData();
    _startVibration();
  }
  
  @override
  void dispose() {
    _pulseController.dispose();
    _slideController.dispose();
    _stopVibration();
    super.dispose();
  }
  
  Future<void> _loadAlarmData() async {
    try {
      final result = await platform.invokeMethod('getAlarmData');
      if (result != null && mounted) {
        setState(() {
          _title = result['title'] ?? '';
          _body = result['body'] ?? '';
          _priority = result['priority'] ?? '';
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[AlarmScreen] Error loading alarm data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  
  Future<void> _startVibration() async {
    // Start vibration pattern
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        // Vibrate pattern: [wait, vibrate, wait, vibrate, ...]
        // Pattern repeats: 1 second vibrate, 0.5 second pause
        Vibration.vibrate(
          pattern: [0, 1000, 500, 1000, 500, 1000, 500, 1000],
          repeat: 0, // Repeat from index 0
        );
        debugPrint('[AlarmScreen] Vibration started');
      }
    } catch (e) {
      debugPrint('[AlarmScreen] Vibration error: $e');
    }
  }
  
  Future<void> _stopVibration() async {
    try {
      await Vibration.cancel();
      debugPrint('[AlarmScreen] Vibration stopped');
    } catch (e) {
      debugPrint('[AlarmScreen] Error stopping vibration: $e');
    }
  }
  
  Future<void> _dismissAlarm() async {
    await _stopVibration();
    try {
      await platform.invokeMethod('dismissAlarm');
    } catch (e) {
      debugPrint('[AlarmScreen] Error dismissing alarm: $e');
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }
  
  void _onVerticalDragUpdate(DragUpdateDetails details) {
    setState(() {
      // Vuốt từ dưới lên (delta.dy âm = lên, dương = xuống)
      _dragOffset -= details.delta.dy;
      if (_dragOffset < 0) _dragOffset = 0;
      if (_dragOffset > 200) _dragOffset = 200;
    });
  }
  
  void _onVerticalDragEnd(DragEndDetails details) {
    if (_dragOffset > 100) {
      // Swipe threshold reached - dismiss alarm
      _slideController.forward().then((_) => _dismissAlarm());
    } else {
      // Reset position
      setState(() {
        _dragOffset = 0;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2B1A24),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.0,
            colors: const [
              Color(0xFF6D1F4A),
              Color(0xFF2B1A24),
              Color(0xFF1A0F16),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Animated pulse overlay
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.center,
                        radius: 0.5 + (_pulseController.value * 0.3),
                        colors: [
                          Color(0xFF6D1F4A).withValues(alpha: _pulseController.value * 0.3),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          
          // Content
          SafeArea(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                const SizedBox(height: 40),
                
                // Time display
                Text(
                  _formatCurrentTime(),
                  style: const TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 72,
                    fontWeight: FontWeight.w300,
                    color: Colors.white,
                    letterSpacing: -2,
                  ),
                ),
                
                const SizedBox(height: 8),
                
                Text(
                  _formatCurrentDate(),
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                
                const Spacer(),
                
                // Alarm icon with pulse animation
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: 1.0 + (_pulseController.value * 0.15),
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFB01F64).withValues(alpha: 0.2),
                          border: Border.all(
                            color: const Color(0xFFB01F64).withValues(alpha: 0.5),
                            width: 3,
                          ),
                        ),
                        child: const Icon(
                          Icons.alarm_rounded,
                          size: 60,
                          color: Color(0xFFFFEFF5),
                        ),
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 32),
                
                // Alarm details
                if (_isLoading)
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFFEFF5)),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      children: [
                        if (_priority.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6D4EA2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _priority,
                              style: const TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        
                        const SizedBox(height: 16),
                        
                        Text(
                          _title.isNotEmpty ? _title : 'Nhắc nhở',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.3,
                          ),
                        ),
                        
                        const SizedBox(height: 12),
                        
                        Container(
                          constraints: const BoxConstraints(maxHeight: 100),
                          child: SingleChildScrollView(
                            child: Text(
                              _body.isNotEmpty ? _body : 'Không có nội dung',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.85),
                                height: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                
                const Spacer(),
                
                // Swipe to dismiss
                GestureDetector(
                  onVerticalDragUpdate: _onVerticalDragUpdate,
                  onVerticalDragEnd: _onVerticalDragEnd,
                  child: Transform.translate(
                    offset: Offset(0, -_dragOffset),
                    child: Opacity(
                      opacity: 1.0 - (_dragOffset / 200),
                      child: Column(
                        children: [
                          Container(
                            width: 60,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          
                          const SizedBox(height: 8),
                          
                          Text(
                            'Vuốt lên để tắt',
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.7),
                              letterSpacing: 0.5,
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFFFEFF5).withValues(alpha: 0.15),
                              border: Border.all(
                                color: const Color(0xFFFFEFF5).withValues(alpha: 0.4),
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.keyboard_arrow_up_rounded,
                              size: 40,
                              color: const Color(0xFFFFEFF5).withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 60),
              ],
            ),
            ),
          ),
          ],
        ),
      ),
    );
  }
  
  String _formatCurrentTime() {
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
  
  String _formatCurrentDate() {
    final now = DateTime.now();
    const weekdays = [
      'Chủ Nhật',
      'Thứ Hai',
      'Thứ Ba',
      'Thứ Tư',
      'Thứ Năm',
      'Thứ Sáu',
      'Thứ Bảy',
    ];
    final weekday = weekdays[now.weekday % 7];
    return '$weekday, ${now.day} Tháng ${now.month}, ${now.year}';
  }
}
