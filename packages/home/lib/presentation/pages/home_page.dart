import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:home/presentation/widgets/home_app_bar.dart';
import 'package:home/presentation/widgets/recent_customers_section.dart';
import 'package:home/presentation/widgets/measurement_input_section.dart';
import 'package:home/presentation/widgets/promotion_banner.dart';
import 'package:home/presentation/widgets/bottom_nav_bar.dart';
import 'package:home/presentation/pages/measurement_dashboard_page.dart';
import 'package:home/presentation/pages/reminder_page.dart';
import 'package:home/presentation/pages/profile_page.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedTab = 0;

  void _navigateToCustomerList() {
    setState(() {
      _selectedTab = 1;
    });
  }

  Widget _buildHomeContent() {
    return Stack(
      children: [
        // Rich background decorations
        Positioned.fill(
          child: IgnorePointer(
            child: Stack(
              children: [
                // Top-right pink glow
                Positioned(
                  top: -90,
                  right: -70,
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [Color(0x28F06292), Color(0x00FFFFFF)],
                      ),
                    ),
                  ),
                ),
                // Mid-left purple glow
                Positioned(
                  top: 380,
                  left: -80,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [Color(0x1A6D4EA2), Color(0x00FFFFFF)],
                      ),
                    ),
                  ),
                ),
                // Bottom-right warm glow
                Positioned(
                  bottom: 60,
                  right: -60,
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [Color(0x20E8849A), Color(0x00FFFFFF)],
                      ),
                    ),
                  ),
                ),
                // Floating subtle icons
                Positioned(
                  top: 290,
                  right: 14,
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 20,
                    color: const Color(0xFFAB2C5D).withValues(alpha: 0.08),
                  ),
                ),
                Positioned(
                  top: 340,
                  right: 30,
                  child: Icon(
                    Icons.content_cut_rounded,
                    size: 16,
                    color: const Color(0xFF6D4EA2).withValues(alpha: 0.07),
                  ),
                ),
                Positioned(
                  top: 580,
                  left: 12,
                  child: Icon(
                    Icons.straighten_rounded,
                    size: 18,
                    color: const Color(0xFFAB2C5D).withValues(alpha: 0.06),
                  ),
                ),
                Positioned(
                  top: 720,
                  right: 20,
                  child: Icon(
                    Icons.local_offer_outlined,
                    size: 16,
                    color: const Color(0xFF6D4EA2).withValues(alpha: 0.06),
                  ),
                ),
                Positioned(
                  bottom: 180,
                  left: 30,
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 15,
                    color: const Color(0xFFAB2C5D).withValues(alpha: 0.07),
                  ),
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                HomeAppBar(
                  onNotificationTap: () {
                    setState(() {
                      _selectedTab = 2;
                    });
                  },
                ),
                const SizedBox(height: 22),
                // Section divider
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          const Color(0xFFEDD2DE).withValues(alpha: 0.6),
                          const Color(0xFFEDD2DE).withValues(alpha: 0.6),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.2, 0.8, 1.0],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                RecentCustomersSection(
                  onViewAllTap: () {
                    setState(() {
                      _selectedTab = 1;
                    });
                  },
                ),
                const SizedBox(height: 24),
                MeasurementInputSection(
                  onCustomerSaved: _navigateToCustomerList,
                ),
                const SizedBox(height: 24),
                const PromotionBanner(),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_selectedTab) {
      0 => _buildHomeContent(),
      1 => const MeasurementDashboardPage(key: ValueKey('dashboard')),
      2 => const ReminderPage(),
      3 => const ProfilePage(),
      _ => _buildHomeContent(),
    };

    return Scaffold(
      extendBody: true,
      backgroundColor: const Color(0xFFFFF5F7),
      body: body,
      bottomNavigationBar: BottomNavBar(
        selectedIndex: _selectedTab,
        onChanged: (index) {
          setState(() {
            _selectedTab = index;
          });
          // Reload customers when switching to dashboard tab
          if (index == 1) {
            context.read<HomeBloc>().add(LoadRecentCustomers());
          }
        },
      ),
    );
  }
}
