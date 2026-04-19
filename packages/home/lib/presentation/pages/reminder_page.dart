import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:hive/hive.dart';
import 'package:core/core.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class _ScheduledReminderView {
  const _ScheduledReminderView({
    required this.id,
    required this.title,
    required this.body,
    required this.priority,
    this.scheduledAt,
  });

  final int id;
  final String title;
  final String body;
  final String priority;
  final DateTime? scheduledAt;
}

class ReminderPage extends StatefulWidget {
  const ReminderPage({super.key});

  @override
  State<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<ReminderPage> {
  final TextEditingController _contentController = TextEditingController();
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 30);
  String _selectedPriority = 'Giao gấp';
  final TextEditingController _customPriorityController = TextEditingController();
  bool _isSaving = false;
  bool _notificationReady = false;
  bool _supportsSystemNotification = true;
  bool _isLoadingReminders = true;
  String? _reminderLoadError;
  List<_ScheduledReminderView> _scheduledReminders = const [];

  static bool _timezoneConfigured = false;
  static const Locale _viLocale = Locale('vi', 'VN');
  static const String _channelId = 'may_do_reminders';
  static const String _channelName = 'Nhắc nhở may đo';
  static const String _channelDescription =
      'Thông báo nhắc lịch cho khách hàng may đo';
  static const String _reminderBoxName = 'scheduled_reminders_box';

  @override
  void initState() {
    super.initState();
    _initNotifications();
  }

  @override
  void dispose() {
    _contentController.dispose();
    _customPriorityController.dispose();
    super.dispose();
  }

  Future<void> _initNotifications() async {
    if (kIsWeb) {
      if (!mounted) {
        return;
      }
      setState(() {
        _supportsSystemNotification = false;
        _notificationReady = false;
      });
      await _loadScheduledReminders();
      return;
    }

    try {
      if (!_timezoneConfigured) {
        tz.initializeTimeZones();
        final timezoneName = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(timezoneName));
        _timezoneConfigured = true;
      }

      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) async {
          debugPrint('[ReminderPage] Notification response: ${response.payload}');
          debugPrint('[ReminderPage] Action ID: ${response.actionId}');
          
          if (response.actionId == 'dismiss') {
            debugPrint('[ReminderPage] Dismiss action triggered');
            return;
          }
          
          if (response.payload != null) {
            try {
              final data = jsonDecode(response.payload!);
              debugPrint('[ReminderPage] Launching alarm screen with data: $data');
              
              // Launch alarm activity via method channel
              const platform = MethodChannel('com.example.lua_dao_app/alarm');
              await platform.invokeMethod('launchAlarmActivity', {
                'title': data['title'] ?? '',
                'body': data['body'] ?? '',
                'priority': data['priority'] ?? '',
              });
            } catch (e) {
              debugPrint('[ReminderPage] Error launching alarm: $e');
            }
          }
        },
      );

      final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      bool isGranted = true;
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDescription,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            enableLights: true,
            ledColor: Color(0xFFB01F64),
          ),
        );

        // Check notification permission
        final enabled = await androidPlugin.areNotificationsEnabled();
        if (enabled == true) {
          isGranted = true;
        } else {
          final requested = await androidPlugin.requestNotificationsPermission();
          isGranted = requested == true;
        }
        
        // Check exact alarm permission (Android 12+)
        if (isGranted) {
          try {
            final canScheduleExactAlarms = await androidPlugin.canScheduleExactNotifications();
            debugPrint('[ReminderPage] Can schedule exact alarms: $canScheduleExactAlarms');
            
            if (canScheduleExactAlarms == false) {
              debugPrint('[ReminderPage] Requesting exact alarm permission...');
              final requested = await androidPlugin.requestExactAlarmsPermission();
              debugPrint('[ReminderPage] Exact alarm permission result: $requested');
            }
          } catch (e) {
            debugPrint('[ReminderPage] Error checking exact alarm permission: $e');
          }
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _supportsSystemNotification = true;
        _notificationReady = isGranted;
      });

      await _loadScheduledReminders();

      if (!isGranted) {
        _showMessage('Bạn chưa cấp quyền thông báo. Hãy bật quyền để nhận nhắc nhở đúng giờ.');
      }
    } catch (e) {
      debugPrint('[ReminderPage] Init notifications error: $e');
      if (!mounted) {
        return;
      }
      setState(() {
        _supportsSystemNotification = false;
        _notificationReady = false;
      });
      await _loadScheduledReminders();
    }
  }

  Future<Box<dynamic>> _openReminderBox() async {
    if (Hive.isBoxOpen(_reminderBoxName)) {
      return Hive.box<dynamic>(_reminderBoxName);
    }
    return Hive.openBox<dynamic>(_reminderBoxName);
  }

  Future<void> _loadScheduledReminders() async {
    try {
      final box = await _openReminderBox();
      final mapped = box.values
          .whereType<Map>()
          .map((raw) {
            final data = Map<String, dynamic>.from(raw);
            final scheduledRaw = data['scheduledAt'];
            final parsed =
                scheduledRaw is String ? DateTime.tryParse(scheduledRaw) : null;
            return _ScheduledReminderView(
              id: data['id'] is int ? data['id'] as int : 0,
              title: (data['title'] as String?) ?? 'Nhắc nhở',
              body: (data['body'] as String?) ?? 'Không có nội dung',
              priority: (data['priority'] as String?) ?? 'Nhắc việc',
              scheduledAt: parsed,
            );
          })
          .where((item) => item.id != 0)
          .toList()
        ..sort((a, b) {
          final aTime = a.scheduledAt;
          final bTime = b.scheduledAt;
          if (aTime == null && bTime == null) {
            return b.id.compareTo(a.id);
          }
          if (aTime == null) {
            return 1;
          }
          if (bTime == null) {
            return -1;
          }
          return aTime.compareTo(bTime);
        });

      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingReminders = false;
        _reminderLoadError = null;
        _scheduledReminders = mapped;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingReminders = false;
        _scheduledReminders = const [];
        _reminderLoadError = 'Không thể đọc danh sách nhắc đã lưu trên thiết bị này.';
      });
    }
  }

  Future<void> _cancelReminder(int id, String title) async {
    // Cancel native alarm
    try {
      const platform = MethodChannel('com.example.lua_dao_app/alarm');
      await platform.invokeMethod('cancelAlarm', {'id': id});
      debugPrint('[ReminderPage] Native alarm cancelled: $id');
    } catch (e) {
      debugPrint('[ReminderPage] Error cancelling native alarm: $e');
    }
    
    final box = await _openReminderBox();
    await box.delete(id);
    await _loadScheduledReminders();
    _showMessage('Đã hủy: $title');
  }

  Future<void> _cancelAllReminders() async {
    if (_scheduledReminders.isEmpty) {
      return;
    }
    
    // Cancel all native alarms
    for (final item in _scheduledReminders) {
      try {
        const platform = MethodChannel('com.example.lua_dao_app/alarm');
        await platform.invokeMethod('cancelAlarm', {'id': item.id});
      } catch (e) {
        debugPrint('[ReminderPage] Error cancelling native alarm ${item.id}: $e');
      }
    }
    
    final box = await _openReminderBox();
    await box.clear();
    await _loadScheduledReminders();
    _showMessage('Đã hủy tất cả nhắc nhở đã đặt');
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      locale: _viLocale,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFB01F64),
              onPrimary: Colors.white,
              surface: Color(0xFFFFFBFD),
              onSurface: Color(0xFF2B1A24),
            ),
            datePickerTheme: const DatePickerThemeData(
              backgroundColor: Color(0xFFFFFBFD),
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(28)),
              ),
              headerForegroundColor: Color(0xFF2B1A24),
              dayForegroundColor: WidgetStatePropertyAll(Color(0xFF3C2D35)),
              todayForegroundColor: WidgetStatePropertyAll(Color(0xFFB01F64)),
              todayBorder: BorderSide(color: Color(0xFFB01F64), width: 1.2),
              confirmButtonStyle: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(Color(0xFFB01F64)),
              ),
              cancelButtonStyle: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(Color(0xFF8E647A)),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _pickTime() async {
    final result = await showDialog<TimeOfDay>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: _SimpleTimePicker(initialTime: _selectedTime),
      ),
    );

    if (result != null) {
      setState(() {
        _selectedTime = result;
      });
    }
  }

  Future<void> _saveReminder() async {
    if (_isSaving) {
      debugPrint('[ReminderPage] Save already in progress, ignoring');
      return;
    }

    final content = _contentController.text.trim();
    if (content.isEmpty) {
      debugPrint('[ReminderPage] Content is empty');
      _showMessage('Vui lòng nhập nội dung nhắc nhở');
      return;
    }

    if (_supportsSystemNotification && !_notificationReady) {
      debugPrint('[ReminderPage] Notification not ready');
      _showMessage('Thông báo chưa sẵn sàng, thử lại sau vài giây');
      return;
    }

    final scheduledDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    if (scheduledDateTime.isBefore(DateTime.now().add(const Duration(minutes: 1)))) {
      debugPrint('[ReminderPage] Scheduled time is in the past');
      _showMessage('Giờ nhắc cần lớn hơn thời điểm hiện tại');
      return;
    }

    debugPrint('[ReminderPage] Starting save process...');
    setState(() {
      _isSaving = true;
    });

    // Add small delay to ensure unique ID
    await Future.delayed(const Duration(milliseconds: 100));
    
    final notificationId =
        DateTime.now().millisecondsSinceEpoch.remainder(1 << 31);

    final notificationTitle = '🔔 Nhắc nhở | $_selectedPriority';
    debugPrint('[ReminderPage] Notification ID: $notificationId');
    debugPrint('[ReminderPage] Scheduled for: $scheduledDateTime');

    if (_supportsSystemNotification) {
      try {
        debugPrint('[ReminderPage] Scheduling notification...');
        
        // Check if we can schedule exact alarms
        final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        if (androidPlugin != null) {
          final canSchedule = await androidPlugin.canScheduleExactNotifications();
          debugPrint('[ReminderPage] Can schedule exact notifications: $canSchedule');
          
          if (canSchedule == false) {
            if (!mounted) return;
            setState(() {
              _isSaving = false;
            });
            _showMessage('Cần cấp quyền "Đặt lịch chính xác" để nhắc đúng giờ.\n\nVui lòng vào Cài đặt > Ứng dụng > MH Studio > Đặt lịch chính xác và bật quyền này.');
            return;
          }
        }
        
        // Create notification details with full-screen intent
        final androidPlatformChannelSpecifics = AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          fullScreenIntent: true,
          category: AndroidNotificationCategory.alarm,
          visibility: NotificationVisibility.public,
          actions: <AndroidNotificationAction>[
            AndroidNotificationAction(
              'dismiss',
              'Tắt',
              cancelNotification: true,
            ),
          ],
        );
        
        final platformChannelSpecifics = NotificationDetails(
          android: androidPlatformChannelSpecifics,
        );
        
        // Schedule the notification
        final scheduledDate = tz.TZDateTime.from(scheduledDateTime, tz.local);
        debugPrint('[ReminderPage] Scheduling for: $scheduledDate');
        
        // Schedule native alarm for full-screen launch
        try {
          const platform = MethodChannel('com.example.lua_dao_app/alarm');
          
          // Check battery optimization first
          try {
            final isIgnoring = await platform.invokeMethod('checkBatteryOptimization');
            debugPrint('[ReminderPage] Battery optimization ignored: $isIgnoring');
            
            if (isIgnoring == false) {
              debugPrint('[ReminderPage] Requesting battery optimization exemption');
              await platform.invokeMethod('requestBatteryOptimization');
            }
          } catch (e) {
            debugPrint('[ReminderPage] Battery optimization check error: $e');
          }
          
          // Check full-screen intent permission (Android 14+)
          try {
            final canUseFullScreen = await platform.invokeMethod('checkFullScreenIntentPermission');
            debugPrint('[ReminderPage] Can use full-screen intent: $canUseFullScreen');
            
            if (canUseFullScreen == false) {
              debugPrint('[ReminderPage] Requesting full-screen intent permission');
              await platform.invokeMethod('requestFullScreenIntentPermission');
            }
          } catch (e) {
            debugPrint('[ReminderPage] Full-screen intent check error: $e');
          }
          
          final success = await platform.invokeMethod('scheduleAlarm', {
            'id': notificationId,
            'title': notificationTitle,
            'body': content,
            'priority': _selectedPriority,
            'triggerAtMillis': scheduledDateTime.millisecondsSinceEpoch,
          });
          
          debugPrint('[ReminderPage] Native alarm scheduled: $success');
          
          if (success != true) {
            throw Exception('Failed to schedule alarm');
          }
        } catch (e) {
          debugPrint('[ReminderPage] Error scheduling native alarm: $e');
          if (!mounted) {
            return;
          }
          setState(() {
            _isSaving = false;
          });
          _showMessage('Không thể đặt lịch nhắc.\n\nVui lòng kiểm tra:\n1. Quyền "Đặt lịch chính xác" trong Cài đặt\n2. Tắt "Tối ưu pin" cho ứng dụng\n3. Quyền "Hiển thị toàn màn hình" (Android 14+)');
          return;
        }
        
        debugPrint('[ReminderPage] Notification scheduled successfully');
      } catch (e, stackTrace) {
        debugPrint('[ReminderPage] Failed to schedule notification: $e');
        debugPrint('[ReminderPage] Stack trace: $stackTrace');
        if (!mounted) {
          return;
        }
        setState(() {
          _isSaving = false;
        });
        _showMessage('Không thể đặt lịch nhắc: $e\n\nVui lòng kiểm tra quyền thông báo trong Cài đặt.');
        return;
      }
    }

    if (!mounted) {
      return;
    }

    try {
      debugPrint('[ReminderPage] Saving to Hive database...');
      final box = await _openReminderBox();
      await box.put(notificationId, {
        'id': notificationId,
        'title': notificationTitle,
        'body': content,
        'priority': _selectedPriority,
        'scheduledAt': scheduledDateTime.toIso8601String(),
      });
      debugPrint('[ReminderPage] Saved to Hive successfully');
    } catch (e) {
      debugPrint('[ReminderPage] Failed to save to Hive: $e');
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
      });
      _showMessage('Không thể lưu nhắc nhở. Vui lòng thử lại.');
      return;
    }

    setState(() {
      _isSaving = false;
    });

    _contentController.clear();
    debugPrint('[ReminderPage] Reloading reminders list...');
    await _loadScheduledReminders();

    if (_supportsSystemNotification) {
      _showMessage('✓ Đã lưu nhắc nhở thành công!\n\nHệ thống sẽ nhắc bạn vào ${_formatDate(scheduledDateTime)} lúc ${_formatTime(_selectedTime)}');
    } else {
      _showMessage('Đã lưu lịch nhắc. Thiết bị này không hỗ trợ thông báo nền.');
    }
    debugPrint('[ReminderPage] Save process completed');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFCFD),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF0DCE4), width: 1.2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEFF5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: Color(0xFFB01F64),
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: const Color(0xFF3A2D32),
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB01F64),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Đã hiểu',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          ..._buildBackgroundDecorations(),
          Positioned(
            top: -80,
            right: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x25D94884), Color(0x00FFFFFF)],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -60,
            child: Container(
              width: 240,
              height: 240,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x1E6D4EA2), Color(0x00FFFFFF)],
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tạo nhắc nhở',
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: const Color(0xFFB01F64),
                    fontWeight: FontWeight.w800,
                    fontSize: 30,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Đặt lịch nhắc theo đúng tiến độ may cho từng khách.',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: const Color(0xFF7E6870),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildTitleBadge('May đo', const Color(0xFFFFEFF5), const Color(0xFFB01F64)),
                    const SizedBox(width: 8),
                    _buildTitleBadge('Lịch hẹn', const Color(0xFFF1EDFD), const Color(0xFF6D4EA2)),
                  ],
                ),
                const SizedBox(height: 18),
                _buildSurfaceCard(
                  watermarkIcon: Icons.drive_file_rename_outline_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle(icon: Icons.edit_note_rounded, title: 'NỘI DUNG NHẮC NHỞ'),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF5F9),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFEFD6E1), width: 1.5),
                        ),
                        child: TextField(
                          controller: _contentController,
                          maxLines: 5,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: const Color(0xFF3A2D32),
                            height: 1.5,
                            fontSize: 15,
                          ),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText:
                                'Nhập nội dung nhắc nhở (ví dụ: Giao váy lụa cho chị Lan)...',
                            hintStyle: AppTextStyles.bodyMedium.copyWith(
                              color: const Color(0xFFB9A3AB),
                              height: 1.5,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _buildSurfaceCard(
                  watermarkIcon: Icons.alarm_on_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle(icon: Icons.calendar_month_rounded, title: 'LỊCH NHẮC'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildDateTimeCard(
                              label: 'Ngày hẹn',
                              value: _formatDateShort(_selectedDate),
                              subtitle: _formatDate(_selectedDate),
                              icon: Icons.event_rounded,
                              iconColor: const Color(0xFFB01F64),
                              onTap: _pickDate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _buildDateTimeCard(
                              label: 'Giờ nhắc',
                              value: _formatTime(_selectedTime),
                              subtitle: 'Nhấn để chọn giờ',
                              icon: Icons.alarm_rounded,
                              iconColor: const Color(0xFF6D4EA2),
                              onTap: _pickTime,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFF4F8), Color(0xFFFFF9FB)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFEED5E0), width: 1.5),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFE4EF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.notifications_active_rounded,
                                color: Color(0xFFB01F64),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Sẽ nhắc vào ${_formatDate(_selectedDate)} lúc ${_formatTime(_selectedTime)}',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: const Color(0xFF6E4F5B),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      _buildSectionTitle(icon: Icons.sell_rounded, title: 'GẮN THẺ ƯU TIÊN'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildPriorityChip(
                                'Giao gấp', const Color(0xFFB01F64), const Color(0xFFFFEFF5)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildPriorityChip(
                                'Mua vải', const Color(0xFF6E585F), const Color(0xFFF3EDF0)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildCustomPriorityChip(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: _isSaving
                          ? const LinearGradient(
                              colors: [Color(0xFF8A6D79), Color(0xFF9E7A88)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            )
                          : const LinearGradient(
                              colors: [Color(0xFFB92162), Color(0xFFD94884)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                      boxShadow: _isSaving
                          ? null
                          : const [
                              BoxShadow(
                                color: Color(0x33B01F64),
                                blurRadius: 16,
                                offset: Offset(0, 7),
                              ),
                            ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: _isSaving ? null : _saveReminder,
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _isSaving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                  : const Icon(Icons.save_outlined, size: 20, color: Colors.white),
                              const SizedBox(width: 10),
                              Text(
                                _isSaving ? 'Đang lưu...' : 'Lưu Nhắc Nhở',
                                style: AppTextStyles.titleMedium.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _buildSurfaceCard(
                  watermarkIcon: Icons.notifications_active_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildSectionTitle(
                              icon: Icons.notifications_none_rounded,
                              title: 'NHẮC ĐÃ ĐẶT',
                            ),
                          ),
                          TextButton.icon(
                            onPressed:
                                _scheduledReminders.isEmpty ? null : _cancelAllReminders,
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFB01F64),
                              textStyle: AppTextStyles.labelLarge.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                            label: const Text('Hủy tất cả'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildReminderListBody(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildBackgroundDecorations() {
    return [
      Positioned(
        top: 120,
        left: -12,
        child: Icon(
          Icons.content_cut_rounded,
          size: 56,
          color: const Color(0xFFB01F64).withValues(alpha: 0.06),
        ),
      ),
      Positioned(
        top: 310,
        right: 6,
        child: Icon(
          Icons.auto_awesome_rounded,
          size: 42,
          color: const Color(0xFF6D4EA2).withValues(alpha: 0.08),
        ),
      ),
      Positioned(
        bottom: 180,
        right: -8,
        child: Icon(
          Icons.local_offer_rounded,
          size: 52,
          color: const Color(0xFFB01F64).withValues(alpha: 0.06),
        ),
      ),
    ];
  }

  Widget _buildTitleBadge(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelMedium.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _buildSurfaceCard({required Widget child, IconData? watermarkIcon}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCFD),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF0DCE4), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0FB01F64),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (watermarkIcon != null)
            Positioned(
              top: 0,
              right: 0,
              child: Icon(
                watermarkIcon,
                size: 46,
                color: const Color(0xFFB01F64).withValues(alpha: 0.08),
              ),
            ),
          child,
        ],
      ),
    );
  }

  Widget _buildSectionTitle({required IconData icon, required String title}) {
    return Row(
      children: [
        Icon(icon, size: 22, color: const Color(0xFFB01F64)),
        const SizedBox(width: 10),
        Text(
          title,
          style: AppTextStyles.titleMedium.copyWith(
            color: const Color(0xFF3A2D32),
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildDateTimeCard({
    required String label,
    required String value,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    required Color iconColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4F8),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFEBCFDB), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE7D4DC)),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: const Color(0xFF6E5460),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: AppTextStyles.titleLarge.copyWith(
                        color: const Color(0xFF2D2428),
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: const Color(0xFF8A7178),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 18,
                color: const Color(0xFFB9A3AB),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriorityChip(String label, Color activeColor, Color activeBg) {
    final selected = _selectedPriority == label;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPriority = label;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? activeColor.withValues(alpha: 0.5) : const Color(0xFFE8D9DF),
            width: selected ? 2 : 1.5,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: AppTextStyles.titleSmall.copyWith(
              color: selected ? activeColor : const Color(0xFF6C585F),
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomPriorityChip() {
    const customColor = Color(0xFF6D4EA2);
    const customBg = Color(0xFFF2EDFD);
    final isCustom = _selectedPriority != 'Giao gấp' && _selectedPriority != 'Mua vải';

    return GestureDetector(
      onTap: () async {
        final result = await showDialog<String>(
          context: context,
          builder: (context) => Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFCFD),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFF0DCE4), width: 1.2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: customBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.edit_rounded,
                          color: customColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Nhập thẻ tùy chỉnh',
                          style: AppTextStyles.titleLarge.copyWith(
                            color: const Color(0xFF3A2D32),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF5F9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFEFD6E1), width: 1.5),
                    ),
                    child: TextField(
                      controller: _customPriorityController,
                      autofocus: true,
                      maxLength: 20,
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: const Color(0xFF3A2D32),
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Ví dụ: Đo lại, Sửa chữa...',
                        hintStyle: AppTextStyles.bodyLarge.copyWith(
                          color: const Color(0xFFB9A3AB),
                        ),
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'Hủy',
                            style: AppTextStyles.titleMedium.copyWith(
                              color: const Color(0xFF8E647A),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            final text = _customPriorityController.text.trim();
                            Navigator.of(context).pop(text.isEmpty ? null : text);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: customColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            'Xong',
                            style: AppTextStyles.titleMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );

        if (result != null && result.isNotEmpty) {
          setState(() {
            _selectedPriority = result;
          });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isCustom ? customBg : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCustom ? customColor.withValues(alpha: 0.5) : const Color(0xFFE8D9DF),
            width: isCustom ? 2 : 1.5,
          ),
          boxShadow: isCustom
              ? [
                  BoxShadow(
                    color: customColor.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isCustom)
                Flexible(
                  child: Text(
                    _selectedPriority,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: customColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                )
              else
                Text(
                  'Khác',
                  style: AppTextStyles.titleSmall.copyWith(
                    color: const Color(0xFF6C585F),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              const SizedBox(width: 4),
              Icon(
                Icons.edit_rounded,
                size: 16,
                color: isCustom ? customColor : const Color(0xFF6C585F),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReminderListBody() {
    if (_isLoadingReminders) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5F9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEFD6E1)),
        ),
        child: const Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (_reminderLoadError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF6FA),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEFD6E1)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline_rounded, color: Color(0xFFB01F64), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _reminderLoadError!,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: const Color(0xFF7E6870),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  _isLoadingReminders = true;
                  _reminderLoadError = null;
                });
                _loadScheduledReminders();
              },
              tooltip: 'Thử lại',
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                foregroundColor: const Color(0xFFB01F64),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 20),
            ),
          ],
        ),
      );
    }

    if (_scheduledReminders.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF6FA),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEFD6E1)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFFFEAF2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.mark_email_unread_outlined, color: Color(0xFFB01F64)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Chưa có nhắc nào. Tạo một lịch ở trên để hệ thống nhắc đúng giờ.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: const Color(0xFF7E6870),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (final reminder in _scheduledReminders)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildReminderItem(reminder),
          ),
      ],
    );
  }

  Widget _buildReminderItem(_ScheduledReminderView reminder) {
    final now = DateTime.now();
    final isExpired = reminder.scheduledAt != null && reminder.scheduledAt!.isBefore(now);
    
    final dueText = reminder.scheduledAt != null
        ? '${_formatDate(reminder.scheduledAt!)} • ${_formatTime(TimeOfDay.fromDateTime(reminder.scheduledAt!))}'
        : 'Đã đặt lịch (không có thời gian chi tiết)';

    return Opacity(
      opacity: isExpired ? 0.5 : 1.0,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isExpired 
                ? [const Color(0xFFF5F5F5), const Color(0xFFEEEEEE)]
                : [const Color(0xFFFFF7FB), const Color(0xFFFFF0F6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isExpired ? const Color(0xFFD0D0D0) : const Color(0xFFEACDD9),
          ),
        ),
        child: Stack(
          children: [
            if (isExpired)
              Positioned.fill(
                child: Center(
                  child: Transform.rotate(
                    angle: -0.2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8A7178).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFF8A7178).withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      child: Text(
                        'ĐÃ QUA',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: const Color(0xFF8A7178),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE4EF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.alarm_on_rounded, color: Color(0xFFB01F64), size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        reminder.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.titleSmall.copyWith(
                          color: const Color(0xFF3A2D32),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3EAFD),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        reminder.priority,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: const Color(0xFF6D4EA2),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  reminder.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: const Color(0xFF6B5860),
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 16, color: Color(0xFF8A6D79)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        dueText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: const Color(0xFF8A6D79),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _cancelReminder(reminder.id, reminder.title),
                      tooltip: 'Hủy nhắc',
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        foregroundColor: const Color(0xFFB01F64),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
        ],
      ),
    ),
    );
  }

  String _formatDate(DateTime date) {
    const weekdays = [
      'Chủ Nhật',
      'Thứ Hai',
      'Thứ Ba',
      'Thứ Tư',
      'Thứ Năm',
      'Thứ Sáu',
      'Thứ Bảy',
    ];
    final weekday = weekdays[date.weekday % 7];
    return '$weekday, ${date.day} Tháng ${date.month}';
  }

  String _formatDateShort(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'Sáng' : 'Chiều';
    return '$hour:$minute $period';
  }
}

class _SimpleTimePicker extends StatefulWidget {
  const _SimpleTimePicker({required this.initialTime});

  final TimeOfDay initialTime;

  @override
  State<_SimpleTimePicker> createState() => _SimpleTimePickerState();
}

class _SimpleTimePickerState extends State<_SimpleTimePicker> {
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;
  late int _selectedHour;
  late int _selectedMinute;
  late DayPeriod _selectedPeriod;

  @override
  void initState() {
    super.initState();
    _selectedHour = widget.initialTime.hourOfPeriod == 0 ? 12 : widget.initialTime.hourOfPeriod;
    _selectedMinute = widget.initialTime.minute;
    _selectedPeriod = widget.initialTime.period;
    
    _hourController = FixedExtentScrollController(initialItem: _selectedHour - 1);
    _minuteController = FixedExtentScrollController(initialItem: _selectedMinute);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  void _confirm() {
    final hour = _selectedPeriod == DayPeriod.am
        ? (_selectedHour == 12 ? 0 : _selectedHour)
        : (_selectedHour == 12 ? 12 : _selectedHour + 12);
    Navigator.of(context).pop(TimeOfDay(hour: hour, minute: _selectedMinute));
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenWidth < 360;
    final isLandscape = screenWidth > screenHeight;
    
    // Wider, more balanced layout
    final dialogPadding = isLandscape ? 14.0 : 16.0;
    final pickerHeight = isSmallScreen ? 145.0 : (isLandscape ? 155.0 : 165.0);
    
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isLandscape ? 50 : 20,
        vertical: 16,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: isLandscape ? 580 : 460,
          maxHeight: screenHeight * 0.82,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFCFD),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF0DCE4), width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1FB01F64),
              blurRadius: 20,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: dialogPadding),
            // Header
            Padding(
              padding: EdgeInsets.symmetric(horizontal: dialogPadding + 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEFF5),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.access_time_rounded,
                      color: Color(0xFFB01F64),
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Chọn giờ nhắc',
                      style: AppTextStyles.titleLarge.copyWith(
                        color: const Color(0xFF3A2D32),
                        fontWeight: FontWeight.w800,
                        fontSize: isSmallScreen ? 18 : 19,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: dialogPadding - 2),
            // Display selected time
            Container(
              margin: EdgeInsets.symmetric(horizontal: dialogPadding + 4),
              padding: EdgeInsets.symmetric(
                vertical: isSmallScreen ? 9 : 11,
                horizontal: 14,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEFF5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEBCFDB), width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _selectedHour.toString().padLeft(2, '0'),
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: isSmallScreen ? 30 : 34,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFB01F64),
                      height: 1.0,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Text(
                      ':',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: isSmallScreen ? 30 : 34,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFB01F64),
                        height: 1.0,
                      ),
                    ),
                  ),
                  Text(
                    _selectedMinute.toString().padLeft(2, '0'),
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: isSmallScreen ? 30 : 34,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFB01F64),
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmallScreen ? 9 : 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6D4EA2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _selectedPeriod == DayPeriod.am ? 'Sáng' : 'Chiều',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: isSmallScreen ? 12 : 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: dialogPadding - 2),
            // Pickers
            SizedBox(
              height: pickerHeight,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(width: dialogPadding + 2),
                  Expanded(
                    child: _buildSimpleScrollPicker(
                      controller: _hourController,
                      itemCount: 12,
                      onSelectedItemChanged: (index) {
                        setState(() {
                          _selectedHour = index + 1;
                        });
                      },
                      itemBuilder: (index) => (index + 1).toString().padLeft(2, '0'),
                      label: 'Giờ',
                      isSmallScreen: isSmallScreen,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildSimpleScrollPicker(
                      controller: _minuteController,
                      itemCount: 60,
                      onSelectedItemChanged: (index) {
                        setState(() {
                          _selectedMinute = index;
                        });
                      },
                      itemBuilder: (index) => index.toString().padLeft(2, '0'),
                      label: 'Phút',
                      isSmallScreen: isSmallScreen,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _buildPeriodToggle(isSmallScreen),
                  SizedBox(width: dialogPadding + 2),
                ],
              ),
            ),
            SizedBox(height: dialogPadding),
            // Buttons
            Padding(
              padding: EdgeInsets.symmetric(horizontal: dialogPadding + 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: Text(
                        'Hủy',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: const Color(0xFF8E647A),
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _confirm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFB01F64),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Xác nhận',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: dialogPadding),
          ],
        ),
      ),
    );
  }

  Widget _buildSimpleScrollPicker({
    required FixedExtentScrollController controller,
    required int itemCount,
    required ValueChanged<int> onSelectedItemChanged,
    required String Function(int) itemBuilder,
    required String label,
    required bool isSmallScreen,
  }) {
    final itemHeight = isSmallScreen ? 44.0 : 48.0;
    final fontSize = isSmallScreen ? 21.0 : 23.0;
    
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: isSmallScreen ? 13 : 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF8E647A),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8FA),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFEBCFDB), width: 1.5),
            ),
            child: ListWheelScrollView.useDelegate(
              controller: controller,
              itemExtent: itemHeight,
              perspective: 0.009,
              diameterRatio: 1.2,
              physics: const FixedExtentScrollPhysics(),
              onSelectedItemChanged: onSelectedItemChanged,
              childDelegate: ListWheelChildLoopingListDelegate(
                children: List.generate(itemCount, (index) {
                  return Center(
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(textScaleFactor: 1.0),
                      child: Text(
                        itemBuilder(index),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          color: const Color(0xFF2D2428),
                          fontWeight: FontWeight.w700,
                          fontSize: fontSize,
                          height: 1.0,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScrollPicker({
    required FixedExtentScrollController controller,
    required int itemCount,
    required ValueChanged<int> onSelectedItemChanged,
    required String Function(int) itemBuilder,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4F8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEBCFDB), width: 1.5),
      ),
      child: Stack(
        children: [
          Center(
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFFFEFF5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEBCFDB), width: 2),
              ),
            ),
          ),
          ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: 56,
            perspective: 0.005,
            diameterRatio: 2.0,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: onSelectedItemChanged,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: itemCount,
              builder: (context, index) {
                return Center(
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(textScaleFactor: 1.0),
                    child: Text(
                      itemBuilder(index),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        color: Color(0xFF2D2428),
                        fontWeight: FontWeight.w700,
                        fontSize: 28,
                        height: 1.2,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodToggle(bool isSmallScreen) {
    final buttonWidth = isSmallScreen ? 74.0 : 80.0;
    final buttonHeight = isSmallScreen ? 54.0 : 58.0;
    
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Buổi',
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: isSmallScreen ? 13 : 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF8E647A),
          ),
        ),
        const SizedBox(height: 6),
        Column(
          children: [
            _buildPeriodButton('Sáng', DayPeriod.am, buttonWidth, buttonHeight, isSmallScreen),
            const SizedBox(height: 6),
            _buildPeriodButton('Chiều', DayPeriod.pm, buttonWidth, buttonHeight, isSmallScreen),
          ],
        ),
      ],
    );
  }

  Widget _buildPeriodButton(String label, DayPeriod period, double width, double height, bool isSmallScreen) {
    final isSelected = _selectedPeriod == period;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPeriod = period;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6D4EA2) : const Color(0xFFF2EDFD),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? const Color(0xFF6D4EA2) : const Color(0xFFE0D4F0),
            width: 1.8,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: isSmallScreen ? 15 : 16,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : const Color(0xFF6D4EA2),
            ),
          ),
        ),
      ),
    );
  }
}
