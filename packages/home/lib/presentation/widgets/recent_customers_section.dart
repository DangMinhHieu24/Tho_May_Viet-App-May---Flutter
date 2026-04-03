import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:core/core.dart';
import '../../domain/entities/customer.dart';
import '../pages/add_customer_page.dart';
import '../pages/customer_detail_page.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';

class RecentCustomersSection extends StatelessWidget {
  final VoidCallback? onViewAllTap;

  const RecentCustomersSection({
    super.key,
    this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFE0ED), Color(0xFFF8D1E0)],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.people_alt_rounded, size: 16, color: Color(0xFFAB2C5D)),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Khách hàng gần đây',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: const Color(0xFF2B1A24),
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: onViewAllTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEFF5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFEDD2DE)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Xem tất cả',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: const Color(0xFFAB2C5D),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: Color(0xFFAB2C5D)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 128,
          child: BlocBuilder<HomeBloc, HomeState>(
            builder: (context, state) {
              if (state is HomeLoading) {
                return const SizedBox(
                  height: 128,
                  child: Center(child: CircularProgressIndicator(color: Color(0xFFAB2C5D))),
                );
              }

              if (state is HomeError) {
                return SizedBox(
                  height: 128,
                  child: Center(
                    child: Text(
                      state.message,
                      style: AppTextStyles.bodySmall.copyWith(color: Colors.red),
                    ),
                  ),
                );
              }

              final customers = state is HomeLoaded ? state.customers : [];
              final sortedCustomers = [...customers]
                ..sort((a, b) => _latestUpdatedAt(b).compareTo(_latestUpdatedAt(a)));

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                clipBehavior: Clip.none,
                padding: const EdgeInsets.only(left: 20, right: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    _buildAddNewButton(context),
                    ...sortedCustomers.asMap().entries.map((entry) {
                      final index = entry.key;
                      final customer = entry.value;
                      final timeText = _formatDate(_latestUpdatedAt(customer));

                      return Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: _buildCustomerItem(
                          context,
                          customer,
                          timeText,
                          index,
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  DateTime _latestUpdatedAt(Customer customer) {
    if (customer.measurements.isNotEmpty) {
      return customer.measurements.first.createdAt;
    }
    return customer.lastVisit;
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Hôm nay';
    } else if (difference.inDays == 1) {
      return 'Hôm qua';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    } else {
      return '${date.day}/${date.month}';
    }
  }

  Widget _buildAddNewButton(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(40),
        onTap: () async {
          final didCreate = await Navigator.of(context).push<bool>(
            MaterialPageRoute<bool>(
              builder: (_) => const AddCustomerPage(),
            ),
          );

          if (!context.mounted) return;

          if (didCreate == true) {
            context.read<HomeBloc>().add(LoadRecentCustomers());
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Column(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFE8F0), Color(0xFFFFF0F7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: const Color(0xFFE8C5D3), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFAB2C5D).withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Color(0xFFAB2C5D),
                  size: 28,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Thêm mới',
                style: AppTextStyles.labelSmall.copyWith(
                  color: const Color(0xFF6E4F5B),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerItem(BuildContext context, Customer customer, String time, int index) {
    final avatarProvider = _avatarProvider(customer.avatarUrl);
    // Alternate gradient colors for visual variety
    final gradientColors = index.isEven
        ? const [Color(0xFFF06292), Color(0xFFAB2C5D)]
        : const [Color(0xFF9C6DB5), Color(0xFF6D4EA2)];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(40),
        onTap: () async {
          final didChange = await Navigator.of(context).push<bool>(
            MaterialPageRoute<bool>(
              builder: (_) => CustomerDetailPage(customer: customer),
            ),
          );

          if (!context.mounted) return;
          if (didChange == true) {
            context.read<HomeBloc>().add(LoadRecentCustomers());
          }
        },
        child: Column(
          children: [
            // Avatar with gradient ring
            Container(
              width: 72,
              height: 72,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: gradientColors.first.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFDF1F3),
                  border: Border.all(color: Colors.white, width: 2),
                  image: avatarProvider != null
                      ? DecorationImage(
                          image: avatarProvider,
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: avatarProvider == null
                    ? Icon(
                        Icons.person_rounded,
                        color: gradientColors.last,
                        size: 28,
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 72,
              child: Text(
                customer.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: const Color(0xFF2B1A24),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              time,
              style: AppTextStyles.labelSmall.copyWith(
                color: const Color(0xFF8A7176),
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  ImageProvider<Object>? _avatarProvider(String? avatarUrl) {
    if (avatarUrl == null || avatarUrl.trim().isEmpty) return null;

    if (avatarUrl.startsWith('data:image')) {
      final parts = avatarUrl.split(',');
      if (parts.length == 2) {
        try {
          final bytes = base64Decode(parts[1]);
          return MemoryImage(Uint8List.fromList(bytes));
        } catch (_) {
          return null;
        }
      }
      return null;
    }

    return NetworkImage(avatarUrl);
  }
}
