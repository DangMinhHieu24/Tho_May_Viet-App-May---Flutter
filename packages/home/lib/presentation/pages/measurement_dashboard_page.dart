import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:core/core.dart';
import '../../domain/entities/customer.dart';
import 'add_customer_page.dart';
import 'customer_detail_page.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';

class MeasurementDashboardPage extends StatefulWidget {
  const MeasurementDashboardPage({super.key});

  @override
  State<MeasurementDashboardPage> createState() => _MeasurementDashboardPageState();
}

class _MeasurementDashboardPageState extends State<MeasurementDashboardPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    // Load customers when page is first created
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<HomeBloc>().add(LoadRecentCustomers());
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final metrics = _DashboardMetrics.fromWidth(screenWidth);

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          ..._buildBackgroundDecorations(),
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  metrics.pagePadding,
                  8,
                  metrics.pagePadding,
                  110,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPageHeader(metrics),
                    SizedBox(height: metrics.blockSpacing),
                    _buildSearchBox(context, metrics),
                    SizedBox(height: metrics.blockSpacing),
                    _buildHeading(context, metrics, _searchQuery),
                    const SizedBox(height: 14),
                    BlocBuilder<HomeBloc, HomeState>(
                  builder: (context, state) {
                    if (state is HomeLoading) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (state is HomeError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          state.message,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }

                    final customers = state is HomeLoaded ? state.customers : <Customer>[];
                    final visibleCustomers = _applySmartSearch(customers, _searchQuery);

                    if (visibleCustomers.isEmpty) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          _searchQuery.trim().isEmpty
                              ? 'Chưa có khách hàng'
                              : 'Không tìm thấy khách phù hợp',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: const Color(0xFF7A666B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: [
                        for (final customer in visibleCustomers) ...[
                          _MeasurementCustomerCard(
                            customer: customer,
                            metrics: metrics,
                            onTap: () async {
                              final didChange = await Navigator.of(context).push<bool>(
                                MaterialPageRoute<bool>(
                                  builder: (_) => CustomerDetailPage(customer: customer),
                                ),
                              );

                              if (!context.mounted) {
                                return;
                              }
                              if (didChange == true) {
                                context.read<HomeBloc>().add(LoadRecentCustomers());
                              }
                            },
                          ),
                          SizedBox(height: metrics.cardGap),
                        ],
                      ],
                    );
                  },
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

  List<Widget> _buildBackgroundDecorations() {
    return [
      Positioned(
        top: -86,
        right: -72,
        child: Container(
          width: 252,
          height: 252,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Color(0x32D94884), Color(0x00FFFFFF)],
            ),
          ),
        ),
      ),
      Positioned(
        bottom: -132,
        left: -92,
        child: Container(
          width: 294,
          height: 294,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Color(0x266D4EA2), Color(0x00FFFFFF)],
            ),
          ),
        ),
      ),
      Positioned(
        top: 248,
        left: -8,
        child: _buildWatermarkGlyph(
          icon: Icons.content_cut_rounded,
          size: 58,
          color: const Color(0xFF6D4EA2),
          alpha: 0.13,
          turns: -0.08,
        ),
      ),
      Positioned(
        top: 332,
        left: 14,
        child: _buildWatermarkGlyph(
          icon: Icons.straighten_rounded,
          size: 26,
          color: const Color(0xFFAB2C5D),
          alpha: 0.14,
          turns: -0.12,
        ),
      ),
      Positioned(
        top: 452,
        left: -2,
        child: _buildWatermarkGlyph(
          icon: Icons.sell_outlined,
          size: 24,
          color: const Color(0xFF6D4EA2),
          alpha: 0.13,
          turns: -0.1,
        ),
      ),
      Positioned(
        top: 300,
        right: -4,
        child: _buildWatermarkGlyph(
          icon: Icons.checkroom_rounded,
          size: 46,
          color: const Color(0xFFAB2C5D),
          alpha: 0.12,
          turns: 0.1,
        ),
      ),
      Positioned(
        top: 378,
        right: 18,
        child: _buildWatermarkGlyph(
          icon: Icons.auto_fix_high_rounded,
          size: 22,
          color: const Color(0xFFAB2C5D),
          alpha: 0.14,
        ),
      ),
      Positioned(
        top: 508,
        right: -6,
        child: _buildWatermarkGlyph(
          icon: Icons.straighten_rounded,
          size: 30,
          color: const Color(0xFF6D4EA2),
          alpha: 0.13,
          turns: 0.08,
        ),
      ),
      Positioned(
        bottom: 286,
        left: 12,
        child: _buildWatermarkGlyph(
          icon: Icons.auto_awesome_rounded,
          size: 28,
          color: const Color(0xFFAB2C5D),
          alpha: 0.13,
        ),
      ),
      Positioned(
        bottom: 214,
        right: 8,
        child: _buildWatermarkGlyph(
          icon: Icons.local_offer_outlined,
          size: 26,
          color: const Color(0xFFAB2C5D),
          alpha: 0.13,
          turns: 0.09,
        ),
      ),
      Positioned(
        bottom: 128,
        left: 10,
        child: _buildWatermarkGlyph(
          icon: Icons.sell_outlined,
          size: 22,
          color: const Color(0xFFAB2C5D),
          alpha: 0.13,
          turns: -0.1,
        ),
      ),
      Positioned(
        bottom: 102,
        right: 22,
        child: _buildWatermarkGlyph(
          icon: Icons.auto_awesome_rounded,
          size: 20,
          color: const Color(0xFF6D4EA2),
          alpha: 0.13,
        ),
      ),
      Positioned(
        bottom: 58,
        right: -2,
        child: _buildWatermarkGlyph(
          icon: Icons.straighten_rounded,
          size: 22,
          color: const Color(0xFFAB2C5D),
          alpha: 0.12,
          turns: 0.08,
        ),
      ),
    ];
  }

  Widget _buildWatermarkGlyph({
    required IconData icon,
    required double size,
    required Color color,
    double alpha = 0.1,
    double turns = 0,
  }) {
    return Transform.rotate(
      angle: turns * 6.283185307179586,
      child: Icon(
        icon,
        size: size,
        color: color.withValues(alpha: alpha),
      ),
    );
  }

  static DateTime _lastUpdatedAt(Customer customer) {
    if (customer.measurements.isNotEmpty) {
      return customer.measurements.first.createdAt;
    }
    return customer.lastVisit;
  }

  List<Customer> _applySmartSearch(List<Customer> customers, String query) {
    final normalizedQuery = _normalizeForSearch(query);
    final digitQuery = _digitsOnly(query);

    if (normalizedQuery.isEmpty && digitQuery.isEmpty) {
      final sorted = [...customers]
        ..sort((a, b) => _lastUpdatedAt(b).compareTo(_lastUpdatedAt(a)));
      return sorted;
    }

    final scored = <({Customer customer, int score, DateTime updatedAt})>[];
    for (final customer in customers) {
      final score = _scoreCustomer(customer, normalizedQuery, digitQuery);
      if (score > 0) {
        scored.add((customer: customer, score: score, updatedAt: _lastUpdatedAt(customer)));
      }
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return b.updatedAt.compareTo(a.updatedAt);
    });

    return scored.map((entry) => entry.customer).toList(growable: false);
  }

  int _scoreCustomer(Customer customer, String normalizedQuery, String digitQuery) {
    final name = _normalizeForSearch(customer.name);
    final phone = _digitsOnly(customer.phoneNumber ?? '');

    var score = 0;

    if (normalizedQuery.isNotEmpty) {
      if (name == normalizedQuery) score += 1000;
      if (name.startsWith(normalizedQuery)) score += 760;
      if (name.contains(normalizedQuery)) score += 420;

      final words = name.split(' ').where((word) => word.isNotEmpty);
      if (words.any((word) => word.startsWith(normalizedQuery))) score += 580;

      if (_isSubsequence(name, normalizedQuery)) score += 170;
    }

    if (digitQuery.isNotEmpty) {
      if (phone == digitQuery) score += 1000;
      if (phone.startsWith(digitQuery)) score += 860;
      if (phone.contains(digitQuery)) score += 640;
      if (_isSubsequence(phone, digitQuery)) score += 220;
    }

    return score;
  }

  String _normalizeForSearch(String input) {
    var normalized = input.toLowerCase().trim();

    normalized = normalized
        .replaceAll(RegExp(r'[àáạảãâầấậẩẫăằắặẳẵ]'), 'a')
        .replaceAll(RegExp(r'[èéẹẻẽêềếệểễ]'), 'e')
        .replaceAll(RegExp(r'[ìíịỉĩ]'), 'i')
        .replaceAll(RegExp(r'[òóọỏõôồốộổỗơờớợởỡ]'), 'o')
        .replaceAll(RegExp(r'[ùúụủũưừứựửữ]'), 'u')
        .replaceAll(RegExp(r'[ỳýỵỷỹ]'), 'y')
        .replaceAll('đ', 'd')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return normalized;
  }

  String _digitsOnly(String input) {
    return input.replaceAll(RegExp(r'\D'), '');
  }

  bool _isSubsequence(String source, String pattern) {
    if (pattern.isEmpty) return true;
    var j = 0;
    for (var i = 0; i < source.length && j < pattern.length; i++) {
      if (source[i] == pattern[j]) {
        j++;
      }
    }
    return j == pattern.length;
  }

  Widget _buildPageHeader(_DashboardMetrics metrics) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Số đo khách hàng',
          style: AppTextStyles.headlineMedium.copyWith(
            color: const Color(0xFFB01F64),
            fontWeight: FontWeight.w800,
            fontSize: metrics.topTitleSize + 12,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Theo dõi cập nhật số đo nhanh và chính xác cho từng khách.',
          style: AppTextStyles.bodyMedium.copyWith(
            color: const Color(0xFF7E6870),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBox(BuildContext context, _DashboardMetrics metrics) {
    return Container(
      height: metrics.searchHeight,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEFD7E2)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFAB2C5D).withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: Color(0xFFF06292), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              textAlignVertical: TextAlignVertical.center,
              cursorColor: const Color(0xFFB01F64),
              cursorHeight: metrics.searchHintSize + 6,
              style: AppTextStyles.bodyMedium.copyWith(
                color: const Color(0xFF574146),
                fontWeight: FontWeight.w600,
                fontSize: metrics.searchHintSize,
                height: 1.15,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                fillColor: Colors.transparent,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                hintText: 'Tìm kiếm tên hoặc số điện thoại...',
                hintStyle: AppTextStyles.bodyMedium.copyWith(
                  color: const Color(0xFF8A7176).withValues(alpha: 0.55),
                  fontWeight: FontWeight.w600,
                  fontSize: metrics.searchHintSize,
                  height: 1.15,
                ),
              ),
            ),
          ),
          if (_searchQuery.trim().isNotEmpty)
            IconButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                });
              },
              icon: const Icon(Icons.close_rounded, size: 18),
              color: const Color(0xFFAB2C5D).withValues(alpha: 0.6),
              splashRadius: 18,
            ),
        ],
      ),
    );
  }

  Widget _buildHeading(BuildContext context, _DashboardMetrics metrics, String query) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        final totalCustomers = state is HomeLoaded ? state.customers.length : 0;
        final filteredCount = state is HomeLoaded
            ? _applySmartSearch(state.customers, query).length
            : 0;
        final titleText = metrics.compact ? 'Danh sách số\nđo' : 'Danh sách số đo';
        final countLabel = query.trim().isEmpty
            ? '$totalCustomers khách hàng trong hệ thống'
            : '$filteredCount/$totalCustomers khách phù hợp';

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleText,
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: const Color(0xFF6D4EA2),
                      fontWeight: FontWeight.w800,
                      height: 1.06,
                      fontSize: metrics.headingSize,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    countLabel,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: const Color(0xFF655056),
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      fontSize: metrics.countSize,
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              height: metrics.ctaHeight,
              padding: EdgeInsets.symmetric(horizontal: metrics.ctaHorizontalPadding),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFAB2C5D), Color(0xFFF06292)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFAB2C5D).withOpacity(0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () async {
                    final didAdd = await Navigator.of(context).push<bool>(
                      MaterialPageRoute<bool>(
                        builder: (_) => const AddCustomerPage(),
                      ),
                    );

                    if (!context.mounted) {
                      return;
                    }
                    if (didAdd == true) {
                      context.read<HomeBloc>().add(LoadRecentCustomers());
                      setState(() {
                        _searchController.clear();
                        _searchQuery = '';
                      });
                    }
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, color: Colors.white, size: metrics.ctaIconSize),
                      Container(
                        width: 1,
                        height: metrics.ctaDividerHeight,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        color: Colors.white.withOpacity(0.35),
                      ),
                      Text(
                        'Thêm mới',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                          fontSize: metrics.ctaTextSize,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MeasurementCustomerCard extends StatelessWidget {
  final Customer customer;
  final _DashboardMetrics metrics;
  final VoidCallback onTap;

  const _MeasurementCustomerCard({
    required this.customer,
    required this.metrics,
    required this.onTap,
  });

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Hôm nay';
    }
    if (difference.inDays == 1) {
      return 'Hôm qua';
    }
    if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    }
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final latestDate = customer.measurements.isNotEmpty
        ? customer.measurements.first.createdAt
        : customer.lastVisit;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(metrics.cardRadius),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(metrics.cardPadding),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFCFE),
            borderRadius: BorderRadius.circular(metrics.cardRadius),
            border: Border.all(color: const Color(0xFFEFD9E3)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFAB2C5D).withOpacity(0.06),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                right: 0,
                child: Icon(
                  Icons.straighten_rounded,
                  size: 40,
                  color: const Color(0xFFAB2C5D).withValues(alpha: 0.08),
                ),
              ),
              Row(
                children: [
                  _buildAvatar(metrics),
                  SizedBox(width: metrics.avatarGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customer.name,
                          style: AppTextStyles.titleMedium.copyWith(
                            color: const Color(0xFF201A1C),
                            fontWeight: FontWeight.w700,
                            fontSize: metrics.nameSize,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          customer.phoneNumber ?? 'Chưa có số điện thoại',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: const Color(0xFF574146),
                            fontWeight: FontWeight.w700,
                            fontSize: metrics.phoneSize,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'CẬP NHẬT: ${_formatDate(latestDate).toUpperCase()}',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: const Color(0xFF6D4EA2).withOpacity(0.65),
                            fontWeight: FontWeight.w700,
                            fontSize: metrics.updatedSize,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: metrics.chevronSize,
                    height: metrics.chevronSize,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7EEF1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFFAB2C5D),
                      size: metrics.chevronIconSize,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(_DashboardMetrics metrics) {
    final avatarUrl = customer.avatarUrl;
    if (avatarUrl != null && avatarUrl.trim().isNotEmpty) {
      final avatarProvider = _avatarProviderFrom(avatarUrl);
      if (avatarProvider != null) {
        return CircleAvatar(
          radius: metrics.avatarRadius,
          backgroundColor: const Color(0xFFF7EEF1),
          backgroundImage: avatarProvider,
        );
      }

      return CircleAvatar(
        radius: metrics.avatarRadius,
        backgroundColor: const Color(0xFFF7EEF1),
        child: const Icon(Icons.person_rounded, color: Color(0xFFAB2C5D)),
      );
    }

    final initials = customer.name
        .split(' ')
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word[0].toUpperCase())
        .join();

    return CircleAvatar(
      radius: metrics.avatarRadius,
      backgroundColor: const Color(0xFFFFD9E1),
      child: Text(
        initials,
        style: AppTextStyles.titleSmall.copyWith(
          color: const Color(0xFFAB2C5D),
          fontWeight: FontWeight.w800,
          fontSize: metrics.initialSize,
        ),
      ),
    );
  }

  ImageProvider<Object>? _avatarProviderFrom(String avatarUrl) {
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

class _DashboardMetrics {
  final bool compact;
  final double pagePadding;
  final double blockSpacing;
  final double topIconSize;
  final double topTitleSize;
  final double searchHeight;
  final double searchHintSize;
  final double headingSize;
  final double countSize;
  final double ctaHeight;
  final double ctaHorizontalPadding;
  final double ctaIconSize;
  final double ctaDividerHeight;
  final double ctaTextSize;
  final double cardGap;
  final double cardPadding;
  final double cardRadius;
  final double avatarRadius;
  final double avatarGap;
  final double nameSize;
  final double phoneSize;
  final double updatedSize;
  final double chevronSize;
  final double chevronIconSize;
  final double initialSize;

  const _DashboardMetrics({
    required this.compact,
    required this.pagePadding,
    required this.blockSpacing,
    required this.topIconSize,
    required this.topTitleSize,
    required this.searchHeight,
    required this.searchHintSize,
    required this.headingSize,
    required this.countSize,
    required this.ctaHeight,
    required this.ctaHorizontalPadding,
    required this.ctaIconSize,
    required this.ctaDividerHeight,
    required this.ctaTextSize,
    required this.cardGap,
    required this.cardPadding,
    required this.cardRadius,
    required this.avatarRadius,
    required this.avatarGap,
    required this.nameSize,
    required this.phoneSize,
    required this.updatedSize,
    required this.chevronSize,
    required this.chevronIconSize,
    required this.initialSize,
  });

  factory _DashboardMetrics.fromWidth(double width) {
    if (width >= 700) {
      return const _DashboardMetrics(
        compact: false,
        pagePadding: 24,
        blockSpacing: 20,
        topIconSize: 23,
        topTitleSize: 18,
        searchHeight: 54,
        searchHintSize: 15,
        headingSize: 34,
        countSize: 13,
        ctaHeight: 60,
        ctaHorizontalPadding: 20,
        ctaIconSize: 18,
        ctaDividerHeight: 24,
        ctaTextSize: 14,
        cardGap: 12,
        cardPadding: 16,
        cardRadius: 22,
        avatarRadius: 24,
        avatarGap: 12,
        nameSize: 18,
        phoneSize: 13,
        updatedSize: 10,
        chevronSize: 34,
        chevronIconSize: 20,
        initialSize: 15,
      );
    }

    return const _DashboardMetrics(
      compact: true,
      pagePadding: 20,
      blockSpacing: 18,
      topIconSize: 22,
      topTitleSize: 17,
      searchHeight: 50,
      searchHintSize: 14,
      headingSize: 26,
      countSize: 12,
      ctaHeight: 58,
      ctaHorizontalPadding: 16,
      ctaIconSize: 18,
      ctaDividerHeight: 22,
      ctaTextSize: 14,
      cardGap: 12,
      cardPadding: 14,
      cardRadius: 22,
      avatarRadius: 24,
      avatarGap: 12,
      nameSize: 18,
      phoneSize: 13,
      updatedSize: 9,
      chevronSize: 32,
      chevronIconSize: 20,
      initialSize: 14,
    );
  }
}
