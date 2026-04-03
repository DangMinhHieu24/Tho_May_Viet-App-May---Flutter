import 'package:flutter/material.dart';
import 'package:core/core.dart';
import 'package:hive/hive.dart';
import 'dart:convert';
import 'dart:typed_data';

class HomeAppBar extends StatefulWidget {
  final VoidCallback? onNotificationTap;

  const HomeAppBar({super.key, this.onNotificationTap});

  @override
  State<HomeAppBar> createState() => _HomeAppBarState();
}

class _HomeAppBarState extends State<HomeAppBar> with SingleTickerProviderStateMixin {
  static const String _profileBoxName = 'user_profile_box';
  static const String _profileKey = 'main_profile';
  static const String _reminderBoxName = 'scheduled_reminders_box';

  String _ownerName = 'Chủ tiệm';
  ImageProvider<Object>? _avatarProvider;
  late AnimationController _bellController;
  int _reminderCount = 0;
  List<Map<String, dynamic>> _upcomingReminders = [];

  final GlobalKey _bellKey = GlobalKey();
  OverlayEntry? _overlayEntry;
  bool _isDropdownOpen = false;

  @override
  void initState() {
    super.initState();
    _bellController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _initProfileBox();
    _loadReminderCount();
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted && _reminderCount > 0) {
        _bellController.forward().then((_) => _bellController.reverse());
      }
    });
  }

  @override
  void dispose() {
    _removeOverlay();
    _bellController.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (mounted) {
      setState(() => _isDropdownOpen = false);
    }
  }

  Future<void> _initProfileBox() async {
    try {
      final box = Hive.isBoxOpen(_profileBoxName)
          ? Hive.box<dynamic>(_profileBoxName)
          : await Hive.openBox<dynamic>(_profileBoxName);

      final raw = box.get(_profileKey);
      final data = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      final name = (data['name'] as String?)?.trim();
      final avatarBase64 = data['avatarBase64'] as String?;

      if (!mounted) return;

      setState(() {
        _ownerName = (name == null || name.isEmpty) ? 'Chủ tiệm' : name;
        _avatarProvider = _avatarProviderFrom(avatarBase64);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _ownerName = 'Chủ tiệm';
        _avatarProvider = null;
      });
    }
  }

  Future<void> _loadReminderCount() async {
    try {
      final box = Hive.isBoxOpen(_reminderBoxName)
          ? Hive.box<dynamic>(_reminderBoxName)
          : await Hive.openBox<dynamic>(_reminderBoxName);

      final now = DateTime.now();
      final reminders = <Map<String, dynamic>>[];

      for (final raw in box.values) {
        if (raw is! Map) continue;
        final data = Map<String, dynamic>.from(raw);
        final scheduledRaw = data['scheduledAt'];
        final parsed = scheduledRaw is String ? DateTime.tryParse(scheduledRaw) : null;
        final id = data['id'] is int ? data['id'] as int : 0;
        if (id == 0) continue;

        reminders.add({
          'id': id,
          'title': (data['title'] as String?) ?? 'Nhắc Nhở May Đo',
          'body': (data['body'] as String?) ?? '',
          'priority': (data['priority'] as String?) ?? 'Nhắc việc',
          'scheduledAt': parsed,
        });
      }

      reminders.sort((a, b) {
        final aTime = a['scheduledAt'] as DateTime?;
        final bTime = b['scheduledAt'] as DateTime?;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return aTime.compareTo(bTime);
      });

      final upcomingCount = reminders.where((r) {
        final dt = r['scheduledAt'] as DateTime?;
        return dt != null && dt.isAfter(now);
      }).length;

      if (!mounted) return;
      setState(() {
        _reminderCount = upcomingCount;
        _upcomingReminders = reminders;
      });
    } catch (_) {}
  }

  ImageProvider<Object>? _avatarProviderFrom(String? avatarBase64) {
    if (avatarBase64 == null || avatarBase64.isEmpty) return null;
    try {
      final bytes = base64Decode(avatarBase64);
      return MemoryImage(Uint8List.fromList(bytes));
    } catch (_) {
      return null;
    }
  }

  void _toggleNotificationDropdown() {
    if (_isDropdownOpen) {
      _removeOverlay();
      return;
    }

    final renderBox = _bellKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final bellPosition = renderBox.localToGlobal(Offset.zero);
    final bellSize = renderBox.size;
    final screenWidth = MediaQuery.sizeOf(context).width;

    // Position dropdown below the bell, aligned to the right
    final arrowRight = screenWidth - bellPosition.dx - bellSize.width / 2;
    final dropdownTop = bellPosition.dy + bellSize.height + 8;

    setState(() => _isDropdownOpen = true);

    _overlayEntry = OverlayEntry(
      builder: (context) => _NotificationDropdownOverlay(
        top: dropdownTop,
        arrowRight: arrowRight,
        screenWidth: screenWidth,
        reminders: _upcomingReminders,
        onClose: _removeOverlay,
        onViewAll: () {
          _removeOverlay();
          widget.onNotificationTap?.call();
        },
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          // Avatar with gradient ring
          Container(
            width: 52,
            height: 52,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFFF06292), Color(0xFFAB2C5D), Color(0xFF6D4EA2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFAB2C5D).withValues(alpha: 0.3),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFF0F5),
                image: _avatarProvider != null
                    ? DecorationImage(image: _avatarProvider!, fit: BoxFit.cover)
                    : null,
              ),
              child: _avatarProvider == null
                  ? const Icon(Icons.person_rounded, size: 26, color: Color(0xFFAB2C5D))
                  : null,
            ),
          ),
          const SizedBox(width: 12),

          // Greeting text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      _getGreeting(),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: const Color(0xFF8A7176),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(_getGreetingEmoji(), style: const TextStyle(fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _ownerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: const Color(0xFFAB2C5D),
                    fontWeight: FontWeight.w800,
                    fontStyle: FontStyle.italic,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),

          // Notification bell
          GestureDetector(
            onTap: _toggleNotificationDropdown,
            child: AnimatedBuilder(
              animation: _bellController,
              builder: (context, child) {
                final angle = _bellController.value * 0.3 *
                    (1 - _bellController.value) * 4 *
                    ((_bellController.value * 8).toInt().isOdd ? -1 : 1);
                return Transform.rotate(angle: angle, child: child);
              },
              child: SizedBox(
                key: _bellKey,
                width: 48,
                height: 48,
                child: Stack(
                  children: [
                    Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isDropdownOpen
                              ? const Color(0xFFFFE0ED)
                              : const Color(0xFFFFF0F5),
                          border: Border.all(
                            color: _isDropdownOpen
                                ? const Color(0xFFD88DA6)
                                : const Color(0xFFEFD6E1),
                            width: _isDropdownOpen ? 2 : 1.5,
                          ),
                          boxShadow: _isDropdownOpen
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFFAB2C5D).withValues(alpha: 0.2),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : [
                                  BoxShadow(
                                    color: const Color(0xFFAB2C5D).withValues(alpha: 0.08),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                        ),
                        child: Icon(
                          _isDropdownOpen
                              ? Icons.notifications_rounded
                              : Icons.notifications_none_rounded,
                          color: const Color(0xFFAB2C5D),
                          size: 22,
                        ),
                      ),
                    ),
                    // Badge
                    if (_reminderCount > 0)
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF5C8A), Color(0xFFE03268)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFE03268).withValues(alpha: 0.4),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              _reminderCount > 9 ? '9+' : '$_reminderCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Chào buổi sáng,';
    if (hour < 18) return 'Chào buổi chiều,';
    return 'Chào buổi tối,';
  }

  String _getGreetingEmoji() {
    final hour = DateTime.now().hour;
    if (hour < 12) return '☀️';
    if (hour < 18) return '🌤️';
    return '🌙';
  }
}

// ──────────────────────────────────────────────
// Notification Dropdown Overlay
// ──────────────────────────────────────────────
class _NotificationDropdownOverlay extends StatefulWidget {
  final double top;
  final double arrowRight;
  final double screenWidth;
  final List<Map<String, dynamic>> reminders;
  final VoidCallback onClose;
  final VoidCallback? onViewAll;

  const _NotificationDropdownOverlay({
    required this.top,
    required this.arrowRight,
    required this.screenWidth,
    required this.reminders,
    required this.onClose,
    this.onViewAll,
  });

  @override
  State<_NotificationDropdownOverlay> createState() =>
      _NotificationDropdownOverlayState();
}

class _NotificationDropdownOverlayState
    extends State<_NotificationDropdownOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );

    _scaleAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    );

    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );

    _slideAnim = Tween<Offset>(
      begin: const Offset(0, -0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _closeWithAnimation() async {
    await _animController.reverse();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final upcomingReminders = widget.reminders.where((r) {
      final dt = r['scheduledAt'] as DateTime?;
      return dt != null && dt.isAfter(now);
    }).toList();

    final pastReminders = widget.reminders.where((r) {
      final dt = r['scheduledAt'] as DateTime?;
      return dt == null || !dt.isAfter(now);
    }).toList();

    final dropdownWidth = widget.screenWidth - 32; // 16px margin each side
    // Position: align right edge near the bell
    final dropdownRight = 16.0;

    return Stack(
      children: [
        // Backdrop
        Positioned.fill(
          child: GestureDetector(
            onTap: () => _closeWithAnimation(),
            child: FadeTransition(
              opacity: _fadeAnim,
              child: Container(
                color: const Color(0xFF201A1C).withValues(alpha: 0.12),
              ),
            ),
          ),
        ),

        // Dropdown
        Positioned(
          top: widget.top,
          right: dropdownRight,
          child: SlideTransition(
            position: _slideAnim,
            child: ScaleTransition(
              scale: _scaleAnim,
              alignment: Alignment(1 - (widget.arrowRight / (dropdownWidth / 2)), -1),
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SizedBox(
                  width: dropdownWidth,
                  child: Material(
                    color: Colors.transparent,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Arrow pointing to bell
                        Padding(
                          padding: EdgeInsets.only(right: widget.arrowRight - dropdownRight + 6),
                          child: CustomPaint(
                            size: const Size(18, 9),
                            painter: _ArrowPainter(),
                          ),
                        ),

                        // Card
                        Container(
                          constraints: BoxConstraints(
                            maxHeight: MediaQuery.sizeOf(context).height * 0.55,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFAFB),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: const Color(0xFFEDD2DE),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFAB2C5D).withValues(alpha: 0.14),
                                blurRadius: 30,
                                offset: const Offset(0, 12),
                              ),
                              BoxShadow(
                                color: const Color(0xFF6D4EA2).withValues(alpha: 0.06),
                                blurRadius: 50,
                                offset: const Offset(0, 20),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Header
                                _buildHeader(upcomingReminders.length),
                                // Divider
                                Container(
                                  height: 1,
                                  margin: const EdgeInsets.symmetric(horizontal: 16),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        const Color(0xFFEDD2DE).withValues(alpha: 0.7),
                                        const Color(0xFFEDD2DE).withValues(alpha: 0.7),
                                        Colors.transparent,
                                      ],
                                      stops: const [0.0, 0.15, 0.85, 1.0],
                                    ),
                                  ),
                                ),

                                // Content
                                if (widget.reminders.isEmpty)
                                  _buildEmptyState()
                                else
                                  Flexible(
                                    child: ListView(
                                      shrinkWrap: true,
                                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                                      children: [
                                        if (upcomingReminders.isNotEmpty) ...[
                                          _buildSectionLabel('SẮP TỚI', upcomingReminders.length),
                                          const SizedBox(height: 6),
                                          ...upcomingReminders
                                              .take(4)
                                              .map((r) => _buildReminderTile(r, isUpcoming: true)),
                                        ],
                                        if (pastReminders.isNotEmpty) ...[
                                          if (upcomingReminders.isNotEmpty) const SizedBox(height: 10),
                                          _buildSectionLabel('ĐÃ QUA', pastReminders.length),
                                          const SizedBox(height: 6),
                                          ...pastReminders
                                              .take(3)
                                              .map((r) => _buildReminderTile(r, isUpcoming: false)),
                                        ],
                                      ],
                                    ),
                                  ),

                                // Footer button
                                _buildFooter(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(int upcomingCount) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFE0ED), Color(0xFFF8D1E0)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.notifications_rounded, size: 18, color: Color(0xFFAB2C5D)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Thông Báo',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: const Color(0xFF2B1A24),
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                if (upcomingCount > 0)
                  Text(
                    '$upcomingCount nhắc nhở sắp tới',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: const Color(0xFF8A7176),
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _closeWithAnimation(),
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFEDD2DE)),
              ),
              child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFF8A7176)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 12,
            decoration: BoxDecoration(
              color: const Color(0xFFAB2C5D),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: AppTextStyles.labelSmall.copyWith(
              color: const Color(0xFF8A7176),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: const Color(0xFFFFE8F0),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Color(0xFFAB2C5D),
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderTile(Map<String, dynamic> reminder, {required bool isUpcoming}) {
    final title = reminder['title'] as String;
    final body = reminder['body'] as String;
    final priority = reminder['priority'] as String;
    final scheduledAt = reminder['scheduledAt'] as DateTime?;
    final pInfo = _getPriorityInfo(priority);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isUpcoming ? Colors.white : const Color(0xFFFDF7F8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUpcoming ? pInfo.borderColor : const Color(0xFFF0E6EA),
          width: isUpcoming ? 1.2 : 0.8,
        ),
        boxShadow: isUpcoming
            ? [BoxShadow(
                color: pInfo.shadowColor,
                blurRadius: 8,
                offset: const Offset(0, 2),
              )]
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Priority icon
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isUpcoming
                    ? [pInfo.color.withValues(alpha: 0.14), pInfo.color.withValues(alpha: 0.06)]
                    : [const Color(0xFFF0E6EA), const Color(0xFFF5EDF0)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              pInfo.icon,
              size: 16,
              color: isUpcoming ? pInfo.color : const Color(0xFFB8A0A8),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isUpcoming ? pInfo.color.withValues(alpha: 0.1) : const Color(0xFFF0E6EA),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        priority,
                        style: TextStyle(
                          color: isUpcoming ? pInfo.color : const Color(0xFFB8A0A8),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (scheduledAt != null)
                      Text(
                        _formatDateTime(scheduledAt),
                        style: TextStyle(
                          color: isUpcoming ? const Color(0xFF6E4F5B) : const Color(0xFFB8A0A8),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isUpcoming ? const Color(0xFF2B1A24) : const Color(0xFF8A7176),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isUpcoming ? const Color(0xFF6E4F5B) : const Color(0xFFB8A0A8),
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFE8F0), Color(0xFFFFF0F7)],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFAB2C5D).withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.notifications_off_rounded,
              size: 26,
              color: Color(0xFFD4A0B5),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Chưa có nhắc nhở',
            style: AppTextStyles.titleSmall.copyWith(
              color: const Color(0xFF6E4F5B),
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tạo nhắc nhở để không quên\nlịch hẹn khách hàng!',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: const Color(0xFF8A7176),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
      child: SizedBox(
        width: double.infinity,
        height: 42,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              _closeWithAnimation().then((_) {
                widget.onViewAll?.call();
              });
            },
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFD44784), Color(0xFFB92F69)],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFAB2C5D).withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.calendar_month_rounded, size: 16, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    'Xem tất cả & Tạo nhắc nhở',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final now = DateTime.now();
    final diff = dt.difference(now);
    final timeStr = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

    if (diff.isNegative) {
      final absDiff = now.difference(dt);
      if (absDiff.inMinutes < 60) return '${absDiff.inMinutes}p trước';
      if (absDiff.inHours < 24) return '${absDiff.inHours}h trước';
      if (absDiff.inDays == 1) return 'Hôm qua $timeStr';
      return '${dt.day}/${dt.month} $timeStr';
    }

    if (diff.inMinutes < 60) return 'Còn ${diff.inMinutes}p';
    if (diff.inHours < 24) return 'Còn ${diff.inHours}h';
    if (diff.inDays == 0) return 'Hôm nay $timeStr';
    if (diff.inDays == 1) return 'Ngày mai $timeStr';
    if (diff.inDays < 7) return 'Còn ${diff.inDays} ngày';
    return '${dt.day}/${dt.month} $timeStr';
  }

  _PriorityInfo _getPriorityInfo(String priority) {
    switch (priority) {
      case 'Giao gấp':
        return _PriorityInfo(
          color: const Color(0xFFE5364B),
          borderColor: const Color(0xFFFFD0D6),
          shadowColor: const Color(0xFFE5364B).withValues(alpha: 0.08),
          icon: Icons.priority_high_rounded,
        );
      case 'Quan trọng':
        return _PriorityInfo(
          color: const Color(0xFFE8852B),
          borderColor: const Color(0xFFFFE4CC),
          shadowColor: const Color(0xFFE8852B).withValues(alpha: 0.08),
          icon: Icons.star_rounded,
        );
      case 'Nhắc lịch':
        return _PriorityInfo(
          color: const Color(0xFF6D4EA2),
          borderColor: const Color(0xFFE2D6F0),
          shadowColor: const Color(0xFF6D4EA2).withValues(alpha: 0.08),
          icon: Icons.calendar_today_rounded,
        );
      default:
        return _PriorityInfo(
          color: const Color(0xFFAB2C5D),
          borderColor: const Color(0xFFEFD6E1),
          shadowColor: const Color(0xFFAB2C5D).withValues(alpha: 0.06),
          icon: Icons.task_alt_rounded,
        );
    }
  }
}

class _PriorityInfo {
  final Color color;
  final Color borderColor;
  final Color shadowColor;
  final IconData icon;

  const _PriorityInfo({
    required this.color,
    required this.borderColor,
    required this.shadowColor,
    required this.icon,
  });
}

// ──────────────────────────────────────────────
// Arrow painter (triangle pointing up to bell)
// ──────────────────────────────────────────────
class _ArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFFAFB)
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = const Color(0xFFEDD2DE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, paint);

    // Only draw the two upper sides, not the bottom
    final borderPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height);
    canvas.drawPath(borderPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
