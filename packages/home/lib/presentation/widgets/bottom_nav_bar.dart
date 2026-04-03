import 'package:flutter/material.dart';
import 'package:core/core.dart';

class BottomNavBar extends StatefulWidget {
  final int? selectedIndex;
  final ValueChanged<int>? onChanged;

  const BottomNavBar({
    super.key,
    this.selectedIndex,
    this.onChanged,
  });

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  int _selectedIndex = 0;

  int get _effectiveSelectedIndex => widget.selectedIndex ?? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 25),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          color: Colors.transparent,
          child: Container(
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(40),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.08),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildNavItem(
                  icon: Icons.home_rounded,
                  label: 'TRANG CHỦ',
                  index: 0,
                ),
                _buildNavItem(
                  icon: Icons.straighten,
                  label: 'SỐ ĐO',
                  index: 1,
                ),
                _buildNavItem(
                  icon: Icons.notifications_active_rounded,
                  label: 'NHẮC NHỞ',
                  index: 2,
                ),
                _buildNavItem(
                  icon: Icons.person_outline,
                  label: 'CÁ NHÂN',
                  index: 3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
  }) {
    final bool selected = _effectiveSelectedIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (widget.onChanged != null) {
            widget.onChanged!(index);
            return;
          }
          setState(() {
            _selectedIndex = index;
          });
        },
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 80,
          alignment: Alignment.center,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: selected
                ? Container(
                    key: ValueKey('selected-$index'),
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFAB2C5D).withOpacity(0.2),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFF06292), Color(0xFFAB2C5D)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Icon(
                          icon,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  )
                : Column(
                    key: ValueKey('normal-$index'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      color: const Color(0xFF6D4EA2).withOpacity(0.6),
                      size: 26,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: const Color(0xFF6D4EA2).withOpacity(0.6),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
          ),
        ),
      ),
    );
  }
}
