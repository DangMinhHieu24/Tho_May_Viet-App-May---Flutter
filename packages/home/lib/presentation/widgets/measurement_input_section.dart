import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:core/core.dart';
import '../../di/injection.dart' as home_di;
import '../../domain/entities/customer.dart';
import '../../domain/entities/measurement.dart';
import '../../domain/repositories/customer_repository.dart';
import '../../domain/repositories/measurement_repository.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_state.dart';
import '../bloc/home_event.dart';

class MeasurementInputSection extends StatefulWidget {
  final VoidCallback? onCustomerSaved;
  
  const MeasurementInputSection({
    super.key,
    this.onCustomerSaved,
  });

  @override
  State<MeasurementInputSection> createState() => _MeasurementInputSectionState();
}

class _MeasurementInputSectionState extends State<MeasurementInputSection> {
  final _bustController = TextEditingController();
  final _waistController = TextEditingController();
  final _hipsController = TextEditingController();

  double? _parseMeasurement(String rawValue) {
    final normalized = rawValue.trim().replaceAll(',', '.');
    if (normalized.isEmpty) {
      return null;
    }
    return double.tryParse(normalized);
  }

  @override
  void initState() {
    super.initState();
  }

  void _showNotice(BuildContext context, String message) {
    // Không hiển thị thông báo nếu widget đã dispose
    if (!mounted) return;
    
    // Không dùng SnackBar nữa vì gây lỗi khi navigation
    // Thay vào đó chỉ print log
    debugPrint('Notice: $message');
  }

  @override
  void dispose() {
    _bustController.dispose();
    _waistController.dispose();
    _hipsController.dispose();
    super.dispose();
  }

  void _handleSubmit(BuildContext context) {
    final bust = _parseMeasurement(_bustController.text);
    final waist = _parseMeasurement(_waistController.text);
    final hip = _parseMeasurement(_hipsController.text);

    final enteredMetrics = <_MeasurementMetric>[];
    if (bust != null) {
      enteredMetrics.add(
        _MeasurementMetric(
          label: 'Vòng ngực',
          value: '${bust.toStringAsFixed(1)} cm',
          note: 'Đầu vào',
        ),
      );
    }
    if (hip != null) {
      enteredMetrics.add(
        _MeasurementMetric(
          label: 'Vòng mông',
          value: '${hip.toStringAsFixed(1)} cm',
          note: 'Đầu vào',
        ),
      );
    }
    if (waist != null) {
      enteredMetrics.add(
        _MeasurementMetric(
          label: 'Vòng eo',
          value: '${waist.toStringAsFixed(1)} cm',
          note: 'Đầu vào',
        ),
      );
    }

    final calculatedMetrics = <_MeasurementMetric>[];
    if (hip != null) {
      final mongResult = (hip / 4) + 4;
      final tungByHip = (hip / 4) + 1.5;
      final dayByHip = (hip / 4) + 1.5;

      calculatedMetrics.addAll([
        _MeasurementMetric(
          label: 'Mông',
          value: '${mongResult.toStringAsFixed(1)} cm',
          note: 'Mông = (Số đo mông / 4) + 4',
        ),
        _MeasurementMetric(
          label: 'Vòng Tùng',
          value: '${tungByHip.toStringAsFixed(1)} cm',
          note: 'Tùng = (Mông / 4) + 1.5',
        ),
        _MeasurementMetric(
          label: 'Hạ Đáy',
          value: '${dayByHip.toStringAsFixed(1)} cm',
          note: 'Hạ đáy = (Mông / 4) + 1.5',
        ),
      ]);
    }

    if (bust != null) {
      final ngucResult = bust / 4;
      calculatedMetrics.insert(
        0,
        _MeasurementMetric(
          label: 'Ngực',
          value: '${ngucResult.toStringAsFixed(1)} cm',
          note: 'Ngực = Số đo ngực / 4',
        ),
      );
    }

    if (waist != null) {
      final eoResult = (waist / 4) + 3;
      calculatedMetrics.insert(
        calculatedMetrics.length > 1 ? 1 : calculatedMetrics.length,
        _MeasurementMetric(
          label: 'Eo',
          value: '${eoResult.toStringAsFixed(1)} cm',
          note: 'Eo = (Số đo eo / 4) + 3',
        ),
      );
    }

    if (calculatedMetrics.isEmpty) {
      _showNotice(context, 'Nhập ít nhất vòng ngực, vòng eo hoặc vòng mông để tính');
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xFF201A1C).withOpacity(0.15),
      builder: (context) {
        return _MeasurementResultSheet(
          enteredMetrics: enteredMetrics,
          calculatedMetrics: calculatedMetrics,
          onCustomerSaved: widget.onCustomerSaved,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeBloc, HomeState>(
      listener: (context, state) {
        if (state is HomeError) {
          _showNotice(context, state.message);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFCFE),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFEFD6E1), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFAB2C5D).withValues(alpha: 0.1),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: const Color(0xFF6D4EA2).withValues(alpha: 0.04),
                blurRadius: 40,
                offset: const Offset(0, 20),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Watermark decorations
              Positioned(
                top: -6,
                right: -4,
                child: Icon(
                  Icons.straighten_rounded,
                  size: 56,
                  color: const Color(0xFFAB2C5D).withValues(alpha: 0.05),
                ),
              ),
              Positioned(
                bottom: 50,
                left: -4,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 30,
                  color: const Color(0xFF6D4EA2).withValues(alpha: 0.05),
                ),
              ),
              Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFE0ED), Color(0xFFF8D1E0)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFAB2C5D).withValues(alpha: 0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.straighten_rounded,
                          color: Color(0xFFAB2C5D),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nhập số đo nhanh',
                              style: AppTextStyles.titleMedium.copyWith(
                                color: const Color(0xFF2B1A24),
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Tính toán tự động từ 3 số đo cơ bản',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: const Color(0xFF8A7176),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMeasurementInput(
                          'VÒNG NGỰC',
                          Icons.woman_2_rounded,
                          _bustController,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMeasurementInput(
                          'VÒNG EO',
                          Icons.accessibility_new_rounded,
                          _waistController,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMeasurementInput(
                          'VÒNG MÔNG',
                          Icons.man_2_rounded,
                          _hipsController,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  BlocBuilder<HomeBloc, HomeState>(
                    builder: (context, state) {
                      final isLoading = state is HomeLoading;

                      return Container(
                        width: double.infinity,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFD44784), Color(0xFFB92F69), Color(0xFF9D2052)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(9999),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFAB2C5D).withValues(alpha: 0.25),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(9999),
                            onTap: isLoading ? null : () => _handleSubmit(context),
                            splashColor: Colors.white.withValues(alpha: 0.15),
                            child: Center(
                              child: isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.calculate_rounded, color: Colors.white, size: 20),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Tính Toán Số Đo',
                                          style: AppTextStyles.labelLarge.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMeasurementInput(
    String label,
    IconData icon,
    TextEditingController controller,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: const Color(0xFF574146).withOpacity(0.7),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
        ),
        _MeasurementInputField(
          label: label,
          icon: icon,
          controller: controller,
        ),
      ],
    );
  }
}

class _MeasurementMetric {
  final String label;
  final String value;
  final String note;

  const _MeasurementMetric({
    required this.label,
    required this.value,
    required this.note,
  });
}

class _MeasurementResultSheet extends StatefulWidget {
  final List<_MeasurementMetric> enteredMetrics;
  final List<_MeasurementMetric> calculatedMetrics;
  final VoidCallback? onCustomerSaved;

  const _MeasurementResultSheet({
    required this.enteredMetrics,
    required this.calculatedMetrics,
    this.onCustomerSaved,
  });

  @override
  State<_MeasurementResultSheet> createState() => _MeasurementResultSheetState();
}

class _MeasurementResultSheetState extends State<_MeasurementResultSheet> {
  final _customerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _kneeController = TextEditingController();
  final _calfController = TextEditingController();
  final _shirtLengthController = TextEditingController();
  final _pantLengthController = TextEditingController();
  final _waistbandController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _customerNameController.dispose();
    _phoneController.dispose();
    _kneeController.dispose();
    _calfController.dispose();
    _shirtLengthController.dispose();
    _pantLengthController.dispose();
    _waistbandController.dispose();
    super.dispose();
  }

  String _valueFor(List<String> possibleLabels) {
    for (final label in possibleLabels) {
      for (final metric in widget.calculatedMetrics) {
        if (metric.label.toLowerCase() == label.toLowerCase()) {
          return metric.value;
        }
      }
      for (final metric in widget.enteredMetrics) {
        if (metric.label.toLowerCase() == label.toLowerCase()) {
          return metric.value;
        }
      }
    }
    return '--';
  }

  Future<void> _saveCustomerProfile(BuildContext context) async {
    if (_isSaving) {
      debugPrint('[MeasurementResult] Already saving, ignoring tap');
      return;
    }

    final customerName = _customerNameController.text.trim();
    
    // Validate: Require customer name
    if (customerName.isEmpty) {
      debugPrint('[MeasurementResult] Customer name is empty');
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFFAB2C5D), size: 28),
              const SizedBox(width: 10),
              const Text('Thiếu thông tin'),
            ],
          ),
          content: const Text('Vui lòng nhập tên khách hàng để lưu hồ sơ.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFAB2C5D),
              ),
              child: const Text('OK', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    debugPrint('[MeasurementResult] Starting save customer profile');
    debugPrint('[MeasurementResult] Customer name: $customerName');
    
    // Parse measurements from calculated metrics
    final bust = _parseMetricValue(_valueFor(['Ngực', 'Vòng ngực']));
    final waist = _parseMetricValue(_valueFor(['Eo', 'Vòng eo']));
    final hip = _parseMetricValue(_valueFor(['Mông', 'Vòng mông']));
    final tung = _parseMetricValue(_valueFor(['Vòng Tùng', 'Tùng']));
    final day = _parseMetricValue(_valueFor(['Hạ Đáy', 'Đáy']));
    
    // Parse optional measurements
    final knee = _parseOptional(_kneeController.text);
    final calf = _parseOptional(_calfController.text);
    final shirtLength = _parseOptional(_shirtLengthController.text);
    final pantLength = _parseOptional(_pantLengthController.text);
    final waistband = _parseOptional(_waistbandController.text);
    final phone = _phoneController.text.trim();

    debugPrint('[MeasurementResult] Measurements: bust=$bust, waist=$waist, hip=$hip, tung=$tung, day=$day');
    debugPrint('[MeasurementResult] Optional: knee=$knee, calf=$calf, shirt=$shirtLength, pant=$pantLength, waistband=$waistband');

    // Create customer
    final customer = Customer(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: customerName,
      phoneNumber: phone.isEmpty ? null : phone,
      avatarUrl: null,
      note: null,
      lastVisit: DateTime.now(),
      measurements: const [],
    );

    debugPrint('[MeasurementResult] Customer created with ID: ${customer.id}');
    debugPrint('[MeasurementResult] Calling CustomerRepository.addCustomer');
    
    try {
      final customerResult = await home_di.sl<CustomerRepository>().addCustomer(customer);
      
      if (!mounted) {
        debugPrint('[MeasurementResult] Widget not mounted after addCustomer');
        return;
      }
      
      await customerResult.fold(
        (failure) async {
          debugPrint('[MeasurementResult] Failed to save customer: ${failure.message}');
          setState(() {
            _isSaving = false;
          });
          
          showDialog(
            context: context,
            builder: (dialogContext) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text('Lỗi'),
              content: Text('Không thể lưu khách hàng: ${failure.message}'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        },
        (_) async {
          debugPrint('[MeasurementResult] Customer saved successfully, now saving measurements');
          
          // Create measurement
          final measurement = Measurement(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            customerId: customer.id,
            bust: bust ?? 0,
            waist: waist ?? 0,
            hips: hip ?? 0,
            skirtRound: tung,
            hipDrop: day ?? 0,
            knee: knee,
            legOpening: calf,
            shirtLength: shirtLength,
            pantsLength: pantLength,
            elastic: waistband,
            createdAt: DateTime.now(),
          );

          debugPrint('[MeasurementResult] Measurement created with ID: ${measurement.id}');
          debugPrint('[MeasurementResult] Calling MeasurementRepository.addMeasurement');
          
          final measurementResult = await home_di.sl<MeasurementRepository>().addMeasurement(measurement);
          
          if (!mounted) {
            debugPrint('[MeasurementResult] Widget not mounted after addMeasurement');
            return;
          }
          
          measurementResult.fold(
            (failure) {
              debugPrint('[MeasurementResult] Failed to save measurement: ${failure.message}');
            },
            (_) {
              debugPrint('[MeasurementResult] Measurement saved successfully');
            },
          );

          // Reload home data and navigate to customer list
          try {
            debugPrint('[MeasurementResult] Attempting to reload home data');
            final navigator = Navigator.of(context);
            final scaffoldMessenger = ScaffoldMessenger.of(context);
            
            setState(() {
              _isSaving = false;
            });

            // Close sheet first
            debugPrint('[MeasurementResult] Closing sheet');
            navigator.pop();
            
            // Navigate to customer list tab
            debugPrint('[MeasurementResult] Navigating to customer list');
            widget.onCustomerSaved?.call();
            
            // Try to reload after a short delay to ensure we're in the customer list tab
            Future.delayed(const Duration(milliseconds: 100), () {
              try {
                // This will work if we're back in the home page context
                if (navigator.context.mounted) {
                  navigator.context.read<HomeBloc>().add(LoadRecentCustomers());
                  debugPrint('[MeasurementResult] Home data reload triggered');
                }
              } catch (e) {
                debugPrint('[MeasurementResult] Could not reload home data: $e');
              }
            });
            
            // Show success message after navigating
            Future.delayed(const Duration(milliseconds: 300), () {
              if (navigator.context.mounted) {
                debugPrint('[MeasurementResult] Showing success message');
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text('✓ Đã lưu hồ sơ cho $customerName'),
                    backgroundColor: const Color(0xFF4CAF50),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            });
          } catch (e) {
            debugPrint('[MeasurementResult] Error during cleanup: $e');
          }
        },
      );
    } catch (e, stackTrace) {
      debugPrint('[MeasurementResult] Exception during save: $e');
      debugPrint('[MeasurementResult] Stack trace: $stackTrace');
      
      if (!mounted) return;
      
      setState(() {
        _isSaving = false;
      });
      
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Lỗi'),
          content: Text('Đã xảy ra lỗi: $e'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  double? _parseMetricValue(String value) {
    if (value == '--') return null;
    final cleaned = value.replaceAll(' cm', '').replaceAll(',', '.').trim();
    return double.tryParse(cleaned);
  }

  double? _parseOptional(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    final value = double.tryParse(normalized);
    if (value == null || value <= 0) return null;
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final bust = _valueFor(['Ngực', 'Vòng ngực']);
    final waist = _valueFor(['Eo', 'Vòng eo']);
    final hip = _valueFor(['Mông', 'Vòng mông']);
    final tung = _valueFor(['Vòng Tùng', 'Tùng']);
    final day = _valueFor(['Hạ Đáy', 'Đáy']);
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.76,
        child: Container(
          padding: EdgeInsets.only(bottom: bottomPadding + 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8F8),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFAB2C5D).withOpacity(0.1),
                blurRadius: 56,
                offset: const Offset(0, -20),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _SheetDotsPainter(),
                  ),
                ),
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDDBFC5).withOpacity(0.5),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Lưu Hồ Sơ Khách Hàng',
                            style: AppTextStyles.titleLarge.copyWith(
                              color: const Color(0xFFAB2C5D),
                              fontWeight: FontWeight.w800,
                              fontStyle: FontStyle.italic,
                              fontSize: 23,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded, size: 32),
                          color: const Color(0xFF574146),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _TechnicalMeasureCard(
                      bust: bust,
                      waist: waist,
                      hip: hip,
                      tung: tung,
                      day: day,
                    ),
                    const SizedBox(height: 12),
                    _CustomerInputCard(
                      label: 'TÊN KHÁCH HÀNG',
                      hint: 'Nhập tên khách hàng...',
                      controller: _customerNameController,
                    ),
                    const SizedBox(height: 12),
                    _CustomerInputCard(
                      label: 'SỐ ĐIỆN THOẠI',
                      hint: 'Nhập số điện thoại...',
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    _CustomerInputCard(
                      label: 'GỐI',
                      hint: 'Ví dụ: 38',
                      controller: _kneeController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      suffixText: 'cm',
                    ),
                    const SizedBox(height: 12),
                    _CustomerInputCard(
                      label: 'ỐNG CHÂN',
                      hint: 'Ví dụ: 22',
                      controller: _calfController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      suffixText: 'cm',
                    ),
                    const SizedBox(height: 12),
                    _CustomerInputCard(
                      label: 'CHIỀU DÀI ÁO',
                      hint: 'Ví dụ: 62',
                      controller: _shirtLengthController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      suffixText: 'cm',
                    ),
                    const SizedBox(height: 12),
                    _CustomerInputCard(
                      label: 'CHIỀU DÀI QUẦN',
                      hint: 'Ví dụ: 98',
                      controller: _pantLengthController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      suffixText: 'cm',
                    ),
                    const SizedBox(height: 12),
                    _CustomerInputCard(
                      label: 'THUN QUẦN',
                      hint: 'Ví dụ: 4',
                      controller: _waistbandController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      suffixText: 'cm',
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFAB2C5D), Color(0xFFF06292)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(9999),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFAB2C5D).withOpacity(0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : () => _saveCustomerProfile(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          disabledBackgroundColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9999),
                          ),
                        ),
                        icon: _isSaving
                            ? const SizedBox(
                                width: 23,
                                height: 23,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_alt_rounded, color: Colors.white, size: 23),
                        label: Text(
                          _isSaving ? 'Đang lưu...' : 'Lưu Hồ Sơ Khách Hàng',
                          style: AppTextStyles.titleSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 19,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerInputCard extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final String? suffixText;

  const _CustomerInputCard({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.suffixText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7EEF1),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFAB2C5D).withOpacity(0.09)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF574146),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              suffixText: suffixText,
              suffixStyle: AppTextStyles.labelSmall.copyWith(
                color: const Color(0xFF8A7176),
                fontWeight: FontWeight.w700,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintStyle: AppTextStyles.titleLarge.copyWith(
                color: const Color(0xFFDDBFC5),
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
              ),
            ),
            style: AppTextStyles.titleMedium.copyWith(
              color: const Color(0xFFAB2C5D),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TechnicalMeasureCard extends StatelessWidget {
  final String bust;
  final String waist;
  final String hip;
  final String tung;
  final String day;

  const _TechnicalMeasureCard({
    required this.bust,
    required this.waist,
    required this.hip,
    required this.tung,
    required this.day,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7EEF1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.straighten, size: 20, color: Color(0xFF6D4EA2)),
              const SizedBox(width: 8),
              Text(
                'Thông Số Kỹ Thuật',
                style: AppTextStyles.titleSmall.copyWith(
                  color: const Color(0xFF6D4EA2),
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _TechnicalMetric(label: 'Vòng Ngực', value: bust)),
              const SizedBox(width: 14),
              Expanded(child: _TechnicalMetric(label: 'Vòng Eo', value: waist)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _TechnicalMetric(label: 'Vòng Mông', value: hip)),
              const SizedBox(width: 14),
              Expanded(child: _TechnicalMetric(label: 'Vòng Tùng', value: tung)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _TechnicalMetric(label: 'Hạ Đáy', value: day)),
              const SizedBox(width: 14),
              const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ],
      ),
    );
  }
}

class _TechnicalMetric extends StatelessWidget {
  final String label;
  final String value;

  const _TechnicalMetric({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFFDDBFC5).withOpacity(0.55),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.titleSmall.copyWith(
                color: const Color(0xFF574146),
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              color: const Color(0xFFAB2C5D),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetDotsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final softCircle = Paint()..color = const Color(0xFFAB2C5D).withOpacity(0.03);
    final tinyDot = Paint()..color = const Color(0xFFAB2C5D).withOpacity(0.035);

    for (double y = 20; y < size.height; y += 96) {
      for (double x = 12; x < size.width; x += 84) {
        canvas.drawCircle(Offset(x, y), 12, softCircle);
        canvas.drawCircle(Offset(x + 30, y + 18), 2, tinyDot);
        canvas.drawCircle(Offset(x + 50, y - 8), 1.6, tinyDot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MeasurementInputField extends StatefulWidget {
  final String label;
  final IconData icon;
  final TextEditingController controller;

  const _MeasurementInputField({
    required this.label,
    required this.icon,
    required this.controller,
  });

  @override
  State<_MeasurementInputField> createState() => _MeasurementInputFieldState();
}

class _MeasurementInputFieldState extends State<_MeasurementInputField> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 54,
      decoration: BoxDecoration(
        color: _isFocused ? const Color(0xFFFFF0F5) : const Color(0xFFFDF3F6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isFocused ? const Color(0xFFD88DA6) : const Color(0xFFEDD2DE),
          width: _isFocused ? 1.5 : 1,
        ),
        boxShadow: _isFocused
            ? [
                BoxShadow(
                  color: const Color(0xFFAB2C5D).withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Stack(
        children: [
          // Icon mờ làm background - căn giữa hoàn toàn
          Positioned.fill(
            child: Align(
              alignment: Alignment.center,
              child: Icon(
                widget.icon,
                color: const Color(0xFFFFD0E0).withValues(alpha: 0.12),
                size: 36,
              ),
            ),
          ),
          
          // Content layer
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Expanded(
                  child: Focus(
                    onFocusChange: (focused) {
                      setState(() => _isFocused = focused);
                    },
                    child: TextField(
                      controller: widget.controller,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        hintText: '00',
                        hintStyle: TextStyle(
                          color: const Color(0xFFDDBFC5).withValues(alpha: 0.5),
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: const Color(0xFF2B1A24),
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                        letterSpacing: 0.8,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
                Text(
                  'cm',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: const Color(0xFF8A7176),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
