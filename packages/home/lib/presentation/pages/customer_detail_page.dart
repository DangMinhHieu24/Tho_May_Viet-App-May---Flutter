import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:ui' show FontFeature;
import 'dart:typed_data';
import 'dart:convert';
import 'package:core/core.dart';
import 'package:image_picker/image_picker.dart';
import '../../di/injection.dart' as home_di;
import '../../domain/usecases/add_measurement.dart';
import '../../domain/repositories/customer_repository.dart';
import '../../domain/repositories/measurement_repository.dart';
import '../../domain/entities/customer.dart';
import '../../domain/entities/measurement.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';

class CustomerDetailPage extends StatefulWidget {
  final Customer customer;

  const CustomerDetailPage({
    super.key,
    required this.customer,
  });

  @override
  State<CustomerDetailPage> createState() => _CustomerDetailPageState();
}

class _CustomerDetailPageState extends State<CustomerDetailPage> {
  late final TextEditingController _noteController;
  late final List<_MeasurementFieldState> _measurementFields;
  late Customer _customer;
  final ImagePicker _imagePicker = ImagePicker();
  bool _isEditingMeasurements = false;
  bool _isPickingAvatar = false;
  bool _isLoadingCustomer = false;
  bool _isSavingMeasurements = false;
  bool _isDeletingCustomer = false;
  bool _hasPersistedChanges = false;
  Uint8List? _avatarBytes;

  @override
  void initState() {
    super.initState();
    _customer = widget.customer;
    _noteController = TextEditingController(
      text: _customer.note ?? '',
    );
    _measurementFields = _buildMeasurementFields(_latestMeasurement(_customer));
    _reloadCustomerFromStorage();
  }

  @override
  void dispose() {
    for (final field in _measurementFields) {
      field.controller.dispose();
    }
    _noteController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F8),
      body: Stack(
        children: [
          Positioned(
            top: -90,
            right: -60,
            child: Container(
              width: 230,
              height: 230,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x22F06292), Color(0x00FFFFFF)],
                ),
              ),
            ),
          ),
          Positioned(
            top: 240,
            left: -16,
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 50,
              color: const Color(0xFF6D4EA2).withValues(alpha: 0.08),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeaderProfile(),
                        const SizedBox(height: 24),
                        _buildMeasurementSectionHeader(),
                        const SizedBox(height: 10),
                        GridView.builder(
                          itemCount: _measurementFields.length,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 14,
                            mainAxisExtent: 120,
                          ),
                          itemBuilder: (context, index) {
                            return _MeasurementStatCard(
                              item: _measurementFields[index],
                              isEditing: _isEditingMeasurements,
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                        _buildFabricEstimateSection(),
                        const SizedBox(height: 22),
                        _buildSectionTitle('GHI CHÚ'),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDF1F3),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: const Color(0xFFECD7DD)),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFAB2C5D).withOpacity(0.05),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                top: -8,
                                right: 4,
                                child: Icon(
                                  Icons.edit,
                                  size: 48,
                                  color: const Color(0xFFBFA8AF).withOpacity(0.35),
                                ),
                              ),
                              CustomPaint(
                                painter: _PaperLinesPainter(),
                                child: TextField(
                                  controller: _noteController,
                                  maxLines: 8,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: const Color(0xFF2A2225),
                                    fontStyle: FontStyle.italic,
                                    height: 1.5,
                                    fontSize: 17,
                                  ),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    hintText: 'Nhập ghi chú cho khách hàng...',
                                    hintStyle: AppTextStyles.bodyMedium.copyWith(
                                      color: const Color(0xFF8A7176),
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 26),
                        Center(
                          child: Column(
                            children: [
                              SizedBox(
                                width: 228,
                                height: 54,
                                child: Opacity(
                                  opacity: _isDeletingCustomer ? 0.72 : 1,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFD44784),
                                          Color(0xFFB92F69),
                                          Color(0xFF9D2052),
                                        ],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x33AB2C5D),
                                          blurRadius: 14,
                                          offset: Offset(0, 7),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(999),
                                        onTap: _isDeletingCustomer ? null : _saveNote,
                                        splashColor: const Color(0xFFFFFFFF).withValues(alpha: 0.14),
                                        highlightColor: const Color(0xFFFFFFFF).withValues(alpha: 0.06),
                                        child: Center(
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.save_outlined, size: 18, color: Colors.white),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Lưu Ghi Chú',
                                                style: AppTextStyles.labelLarge.copyWith(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 17,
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
                              const SizedBox(height: 10),
                              TextButton.icon(
                                onPressed: _isDeletingCustomer ? null : _confirmDeleteCustomer,
                                icon: _isDeletingCustomer
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.delete_forever_rounded, size: 17),
                                label: Text(
                                  _isDeletingCustomer ? 'Đang xóa khách hàng...' : 'Xóa khách hàng',
                                  style: AppTextStyles.labelMedium.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF8B0E45),
                                  textStyle: const TextStyle(decoration: TextDecoration.underline),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Measurement? _latestMeasurement(Customer customer) {
    if (customer.measurements.isEmpty) {
      return null;
    }
    return customer.measurements.first;
  }

  List<_MeasurementFieldState> _buildMeasurementFields(Measurement? latest) {
    return [
      // Row 1 (No.1): Green on left, red on right
      _MeasurementFieldState(label: 'DÀI ÁO', controller: TextEditingController(text: _formatMetric(latest?.shirtLength))),
      _MeasurementFieldState(label: 'DÀI QUẦN', controller: TextEditingController(text: _formatMetric(latest?.pantsLength))),

      // Row 2 (No.2)
      _MeasurementFieldState(label: 'NGỰC', controller: TextEditingController(text: _formatMetric(latest?.bust))),
      _MeasurementFieldState(label: 'HẠ ĐÁY', controller: TextEditingController(text: _formatMetric(latest?.hipDrop))),

      // Row 3 (No.3)
      _MeasurementFieldState(label: 'VÒNG TÙNG', controller: TextEditingController(text: _formatMetric(_defaultSkirtRound(latest)))),
      _MeasurementFieldState(label: 'VÒNG MÔNG', controller: TextEditingController(text: _formatMetric(latest?.hips))),

      // Row 4 (No.4)
      _MeasurementFieldState(label: 'THUN', controller: TextEditingController(text: _formatMetric(latest?.elastic))),
      _MeasurementFieldState(label: 'GỐI', controller: TextEditingController(text: _formatMetric(latest?.knee))),

      // Row 5 (No.5)
      _MeasurementFieldState(label: 'VÒNG EO', controller: TextEditingController(text: _formatMetric(latest?.waist))),
      _MeasurementFieldState(label: 'ỐNG', controller: TextEditingController(text: _formatMetric(latest?.legOpening))),
    ];
  }

  String _formatMetric(double? value) {
    if (value == null || value <= 0) {
      return '';
    }
    final rounded = value.toStringAsFixed(1);
    return rounded.endsWith('.0') ? rounded.substring(0, rounded.length - 2) : rounded;
  }

  double? _defaultSkirtRound(Measurement? latest) {
    if (latest == null) return null;
    if (latest.skirtRound != null && latest.skirtRound! > 0) {
      return latest.skirtRound;
    }
    if (latest.hips <= 0) {
      return null;
    }
    return (latest.hips / 4) + 1.5;
  }

  Future<void> _handleEditTap() async {
    debugPrint('[CustomerDetail] _handleEditTap called, _isEditingMeasurements=$_isEditingMeasurements, _isSavingMeasurements=$_isSavingMeasurements');
    
    if (!_isEditingMeasurements) {
      debugPrint('[CustomerDetail] Entering edit mode');
      setState(() {
        _isEditingMeasurements = true;
      });
      return;
    }
    
    if (_isSavingMeasurements) {
      debugPrint('[CustomerDetail] Already saving, ignoring tap');
      return;
    }

    debugPrint('[CustomerDetail] Starting save process');
    FocusScope.of(context).unfocus();
    
    setState(() {
      _isSavingMeasurements = true;
    });
    debugPrint('[CustomerDetail] Set _isSavingMeasurements=true');

    final isSaved = await _saveMeasurements();
    debugPrint('[CustomerDetail] _saveMeasurements returned: $isSaved');
    
    if (!mounted) {
      debugPrint('[CustomerDetail] Widget not mounted after save');
      return;
    }

    debugPrint('[CustomerDetail] Updating state after save');
    setState(() {
      _isSavingMeasurements = false;
      if (isSaved) {
        _isEditingMeasurements = false;
      }
    });
    debugPrint('[CustomerDetail] State updated: _isSavingMeasurements=false, _isEditingMeasurements=${!isSaved ? true : false}');
  }

  Widget _buildTopActionIcon() {
    if (_isSavingMeasurements) {
      return const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFB01F64)),
        ),
      );
    }

    return Icon(
      _isEditingMeasurements ? Icons.save_rounded : Icons.edit_rounded,
      size: 20,
      color: const Color(0xFFB01F64),
    );
  }

  Future<bool> _saveMeasurements() async {
    debugPrint('[CustomerDetail] Starting _saveMeasurements');
    
    final bust = _optionalValueByLabel('NGỰC');
    final waist = _optionalValueByLabel('VÒNG EO');
    final hips = _optionalValueByLabel('VÒNG MÔNG');
    final hipDrop = _optionalValueByLabel('HẠ ĐÁY');
    final skirtRound = _optionalValueByLabel('VÒNG TÙNG');
    final knee = _optionalValueByLabel('GỐI');
    final legOpening = _optionalValueByLabel('ỐNG');
    final shirtLength = _optionalValueByLabel('DÀI ÁO');
    final pantsLength = _optionalValueByLabel('DÀI QUẦN');
    final elastic = _optionalValueByLabel('THUN');

    debugPrint('[CustomerDetail] Measurements: bust=$bust, waist=$waist, hips=$hips, hipDrop=$hipDrop');
    debugPrint('[CustomerDetail] Measurements: skirtRound=$skirtRound, knee=$knee, legOpening=$legOpening');
    debugPrint('[CustomerDetail] Measurements: shirtLength=$shirtLength, pantsLength=$pantsLength, elastic=$elastic');

    // Check if at least one measurement is provided
    if (bust == null && waist == null && hips == null && hipDrop == null &&
        skirtRound == null && knee == null && legOpening == null &&
        shirtLength == null && pantsLength == null && elastic == null) {
      debugPrint('[CustomerDetail] No measurements provided');
      _showSnackBar('Vui lòng nhập ít nhất một số đo.');
      return false;
    }

    debugPrint('[CustomerDetail] At least one measurement provided, creating params');
    
    final params = AddMeasurementParams(
      customerId: _customer.id,
      bust: bust ?? 0,
      waist: waist ?? 0,
      hips: hips ?? 0,
      hipDrop: hipDrop ?? 0,
      skirtRound: skirtRound,
      knee: knee,
      legOpening: legOpening,
      shirtLength: shirtLength,
      pantsLength: pantsLength,
      elastic: elastic,
    );

    debugPrint('[CustomerDetail] Calling AddMeasurement usecase');
    final result = await home_di.sl<AddMeasurement>().call(params);
    
    if (!mounted) {
      debugPrint('[CustomerDetail] Widget not mounted after save');
      return false;
    }

    var succeeded = true;
    result.fold(
      (failure) {
        debugPrint('[CustomerDetail] Save failed: ${failure.message}');
        succeeded = false;
        _showSnackBar(failure.message);
      },
      (_) {
        debugPrint('[CustomerDetail] Save successful');
        final savedMeasurement = Measurement(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          customerId: _customer.id,
          bust: bust ?? 0,
          waist: waist ?? 0,
          hips: hips ?? 0,
          skirtRound: skirtRound,
          hipDrop: hipDrop ?? 0,
          knee: knee,
          legOpening: legOpening,
          shirtLength: shirtLength,
          pantsLength: pantsLength,
          elastic: elastic,
          createdAt: DateTime.now(),
        );

        setState(() {
          _customer = Customer(
            id: _customer.id,
            name: _customer.name,
            phoneNumber: _customer.phoneNumber,
            avatarUrl: _customer.avatarUrl,
            note: _customer.note,
            lastVisit: DateTime.now(),
            measurements: [savedMeasurement, ..._customer.measurements],
          );
        });

        _showSnackBar('Đã lưu số đo khách hàng');
        _hasPersistedChanges = true;
        // Reload home data if bloc is available
        try {
          context.read<HomeBloc>().add(LoadRecentCustomers());
        } catch (e) {
          debugPrint('[CustomerDetail] HomeBloc not available: $e');
        }
      },
    );

    debugPrint('[CustomerDetail] _saveMeasurements completed, succeeded=$succeeded');
    return succeeded;
  }

  double? _valueByLabel(String label) {
    for (final field in _measurementFields) {
      if (field.label == label) {
        final raw = field.controller.text.trim().replaceAll(',', '.');
        if (raw.isEmpty) {
          return null;
        }
        final value = double.tryParse(raw);
        if (value == null || value <= 0) {
          return null;
        }
        return value;
      }
    }
    return null;
  }

  double? _optionalValueByLabel(String label) {
    for (final field in _measurementFields) {
      if (field.label == label) {
        final raw = field.controller.text.trim().replaceAll(',', '.');
        if (raw.isEmpty) {
          return null;
        }
        final value = double.tryParse(raw);
        if (value == null || value <= 0) {
          return null;
        }
        return value;
      }
    }
    return null;
  }

  Future<void> _saveNote() async {
    final updatedCustomer = Customer(
      id: _customer.id,
      name: _customer.name,
      phoneNumber: _customer.phoneNumber,
      avatarUrl: _customer.avatarUrl,
      note: _noteController.text.trim(),
      lastVisit: _customer.lastVisit,
      measurements: _customer.measurements,
    );

    final result = await home_di.sl<CustomerRepository>().updateCustomer(updatedCustomer);
    if (!mounted) {
      return;
    }

    result.fold(
      (failure) {
        _showSnackBar('Không thể lưu ghi chú');
      },
      (_) {
        setState(() {
          _customer = updatedCustomer;
        });
        _showSnackBar('Đã lưu ghi chú');
        _hasPersistedChanges = true;
        context.read<HomeBloc>().add(LoadRecentCustomers());
      },
    );

    await _reloadCustomerFromStorage();
  }

  Future<void> _confirmDeleteCustomer() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Xóa khách hàng?'),
          content: Text(
            'Bạn sắp xóa hồ sơ của ${_customer.name}. Hành động này không thể hoàn tác.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF8B0E45),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _deleteCustomer();
    }
  }

  Future<void> _deleteCustomer() async {
    if (_isDeletingCustomer) {
      return;
    }

    setState(() {
      _isDeletingCustomer = true;
    });

    try {
      debugPrint('[CustomerDetail] Starting delete customer: ${_customer.id}');
      
      final measurementRepository = home_di.sl<MeasurementRepository>();
      final measurementListResult =
          await measurementRepository.getMeasurementsByCustomerId(_customer.id);

      await measurementListResult.fold(
        (failure) async {
          debugPrint('[CustomerDetail] Failed to get measurements: ${failure.message}');
        },
        (measurements) async {
          debugPrint('[CustomerDetail] Found ${measurements.length} measurements to delete');
          for (final measurement in measurements) {
            await measurementRepository.deleteMeasurement(measurement.id);
            debugPrint('[CustomerDetail] Deleted measurement: ${measurement.id}');
          }
        },
      );

      debugPrint('[CustomerDetail] Deleting customer from repository');
      final deleteResult = await home_di.sl<CustomerRepository>().deleteCustomer(_customer.id);
      
      if (!mounted) {
        return;
      }

      setState(() {
        _isDeletingCustomer = false;
      });

      deleteResult.fold(
        (failure) {
          debugPrint('[CustomerDetail] Delete failed: ${failure.message}');
          _showSnackBar('Không thể xóa khách hàng: ${failure.message}');
        },
        (_) {
          debugPrint('[CustomerDetail] Delete successful, navigating back');
          _hasPersistedChanges = true;
          
          // Try to reload home bloc if available
          try {
            if (mounted) {
              context.read<HomeBloc>().add(LoadRecentCustomers());
            }
          } catch (e) {
            debugPrint('[CustomerDetail] HomeBloc not available during delete: $e');
          }
          
          if (mounted) {
            Navigator.of(context).pop(true);
          }
        },
      );
    } catch (e, stackTrace) {
      debugPrint('[CustomerDetail] Delete error: $e');
      debugPrint('[CustomerDetail] Stack trace: $stackTrace');
      
      if (!mounted) return;
      
      setState(() {
        _isDeletingCustomer = false;
      });
      
      _showSnackBar('Lỗi khi xóa khách hàng: $e');
    }
  }

  Widget _buildFabricEstimateSection() {
    final pantsController = _controllerByLabel('DÀI QUẦN');
    final shirtController = _controllerByLabel('DÀI ÁO');

    return AnimatedBuilder(
      animation: Listenable.merge([pantsController, shirtController]),
      builder: (context, _) {
        final pantsLength = _parseOptionalNumber(pantsController.text);
        final shirtLength = _parseOptionalNumber(shirtController.text);
        final canCalculate = pantsLength != null && shirtLength != null;
        final totalFabric = canCalculate ? pantsLength + 7 + shirtLength + 8 : null;
        final totalFabricMeter = canCalculate ? totalFabric! / 100 : null;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFAFC),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFECD3DD)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.content_cut_rounded, size: 19, color: Color(0xFFB01F64)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ước tính số vải',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: const Color(0xFF2B2428),
                        fontWeight: FontWeight.w800,
                        fontSize: 33 / 2,
                      ),
                    ),
                  ),
                  if (canCalculate)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFAB2C5D).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Đã đủ dữ liệu',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: const Color(0xFF8B0E45),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDF1F5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFEFD9E1)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      canCalculate ? _formatMetric(totalFabric) : '--',
                      style: AppTextStyles.headlineMedium.copyWith(
                        color: canCalculate ? const Color(0xFFB01F64) : const Color(0xFFC39AA8),
                        fontWeight: FontWeight.w900,
                        fontSize: 34,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        'cm',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: const Color(0xFF7C666C),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      canCalculate ? '${totalFabricMeter!.toStringAsFixed(2)} m' : '-- m',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: const Color(0xFF6D4EA2),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildFormulaInputChip(
                      label: 'DÀI QUẦN',
                      value: pantsLength,
                      accent: const Color(0xFF6D4EA2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildFormulaInputChip(
                      label: 'DÀI ÁO',
                      value: shirtLength,
                      accent: const Color(0xFFB01F64),
                    ),
                  ),
                ],
              ),
              if (!canCalculate) ...[
                const SizedBox(height: 9),
                Text(
                  'Chưa tính toán được: cần nhập Dài quần và Dài áo.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: const Color(0xFF8B0E45),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildFormulaInputChip({
    required String label,
    required double? value,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEED6DF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: const Color(0xFF7A666B),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value == null ? '--' : _formatMetric(value),
                  style: AppTextStyles.titleMedium.copyWith(
                    color: value == null ? const Color(0xFFC39AA8) : accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 35 / 2,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(
              'cm',
              style: AppTextStyles.bodySmall.copyWith(
                color: const Color(0xFF574146).withValues(alpha: 0.6),
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextEditingController _controllerByLabel(String label) {
    for (final field in _measurementFields) {
      if (field.label == label) {
        return field.controller;
      }
    }
    throw StateError('Không tìm thấy field: $label');
  }

  double? _parseOptionalNumber(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) {
      return null;
    }
    final value = double.tryParse(normalized);
    if (value == null || value <= 0) {
      return null;
    }
    return value;
  }

  Widget _buildTopBar(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCFE).withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0D9E3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12AB2C5D),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(_hasPersistedChanges),
            splashRadius: 22,
            icon: const Icon(
              Icons.chevron_left_rounded,
              size: 30,
              color: Color(0xFFAB2C5D),
            ),
          ),
          Expanded(
            child: Text(
              'Hồ Sơ Khách',
              textAlign: TextAlign.center,
              style: AppTextStyles.titleLarge.copyWith(
                color: const Color(0xFF6A2F48),
                fontWeight: FontWeight.w700,
                fontSize: 21,
                letterSpacing: 0.2,
                height: 1.08,
              ),
            ),
          ),
          IconButton(
            onPressed: _handleEditTap,
            splashRadius: 22,
            icon: _buildTopActionIcon(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderProfile() {
    final customer = _customer;
    final avatarImageProvider = _buildAvatarImageProvider(customer);

    return Center(
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: 168,
                height: 168,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Color(0x44F49AB6), Color(0x00FFFFFF)],
                  ),
                  border: Border.all(color: const Color(0x33AB2C5D), width: 1.5),
                ),
              ),
              Container(
                width: 148,
                height: 148,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFD9E6), Color(0xFFF8C8D9)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFAB2C5D).withValues(alpha: 0.2),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 67,
                  backgroundColor: const Color(0xFFFCECF2),
                  backgroundImage: avatarImageProvider,
                  child: avatarImageProvider == null
                      ? Text(
                          _initials(customer.name),
                          style: AppTextStyles.headlineMedium.copyWith(
                            color: const Color(0xFFAB2C5D),
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : null,
                ),
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _showAvatarPickerSheet,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFAB2C5D),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFFFF4F7), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFAB2C5D).withValues(alpha: 0.34),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: _isPickingAvatar
                          ? const Padding(
                              padding: EdgeInsets.all(10),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(Icons.photo_camera_rounded, size: 18, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            customer.name,
            style: AppTextStyles.headlineMedium.copyWith(
              color: const Color(0xFF201A1C),
              fontWeight: FontWeight.w700,
              fontSize: 24,
              height: 1.02,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _formatPhone(customer.phoneNumber),
            style: AppTextStyles.titleMedium.copyWith(
              color: const Color(0xFF2E2529),
              letterSpacing: 2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 1,
          color: const Color(0xFFB01F64),
        ),
        const SizedBox(width: 12),
        Text(
          text,
          style: AppTextStyles.labelMedium.copyWith(
            color: const Color(0xFFB01F64),
            fontWeight: FontWeight.w700,
            letterSpacing: 3.6,
          ),
        ),
      ],
    );
  }

  Widget _buildMeasurementSectionHeader() {
    return Row(
      children: [
        const Icon(
          Icons.straighten_rounded,
          size: 17,
          color: Color(0xFFB01F64),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Số Đo Chi Tiết',
            style: AppTextStyles.titleMedium.copyWith(
              color: const Color(0xFF2B2428),
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
        ),
        Text(
          'ĐƠN VỊ: CM',
          style: AppTextStyles.labelSmall.copyWith(
            color: const Color(0xFFCB6C92),
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  String _initials(String name) {
    final chunks = name
        .split(' ')
        .where((part) => part.trim().isNotEmpty)
        .toList(growable: false);

    if (chunks.isEmpty) {
      return 'KH';
    }

    return chunks
        .take(2)
        .map((word) => word[0].toUpperCase())
        .join();
  }

  String _formatPhone(String? phone) {
    if (phone == null || phone.trim().isEmpty) {
      return 'Chưa có số điện thoại';
    }

    final clean = phone.replaceAll(' ', '');
    if (clean.length != 10) {
      return phone;
    }

    return '${clean.substring(0, 3)} ${clean.substring(3, 6)} ${clean.substring(6)}';
  }

  ImageProvider<Object>? _buildAvatarImageProvider(Customer customer) {
    if (_avatarBytes != null) {
      return MemoryImage(_avatarBytes!);
    }

    final avatarUrl = customer.avatarUrl;
    if (avatarUrl == null || avatarUrl.trim().isEmpty) {
      return null;
    }

    if (avatarUrl.startsWith('data:image')) {
      final parts = avatarUrl.split(',');
      if (parts.length == 2) {
        try {
          final bytes = base64Decode(parts[1]);
          return MemoryImage(bytes);
        } catch (_) {
          return null;
        }
      }
    }

    return NetworkImage(avatarUrl);
  }

  Future<void> _showAvatarPickerSheet() async {
    if (_isPickingAvatar) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFF8F8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 46,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD7BDC6),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Thay đổi ảnh đại diện',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: const Color(0xFF201A1C),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                _AvatarActionTile(
                  icon: Icons.photo_library_rounded,
                  title: 'Chọn từ thư viện',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickAvatarFrom(ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 10),
                _AvatarActionTile(
                  icon: Icons.photo_camera_rounded,
                  title: 'Chụp ảnh mới',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickAvatarFrom(ImageSource.camera);
                  },
                ),
                if (_avatarBytes != null ||
                    (_customer.avatarUrl != null && _customer.avatarUrl!.trim().isNotEmpty)) ...[
                  const SizedBox(height: 10),
                  _AvatarActionTile(
                    icon: Icons.delete_outline_rounded,
                    title: 'Xóa ảnh đại diện',
                    color: const Color(0xFF8B0E45),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _removeAvatar();
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAvatarFrom(ImageSource source) async {
    setState(() {
      _isPickingAvatar = true;
    });

    try {
      final file = await _imagePicker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 1400,
      );

      if (file == null) {
        return;
      }

      final bytes = await file.readAsBytes();
      if (!mounted) return;

      setState(() {
        _avatarBytes = bytes;
      });

      await _saveAvatar(bytes);
    } finally {
      if (mounted) {
        setState(() {
          _isPickingAvatar = false;
        });
      }
    }
  }

  Future<void> _saveAvatar(Uint8List bytes) async {
    final avatarDataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    final updatedCustomer = Customer(
      id: _customer.id,
      name: _customer.name,
      phoneNumber: _customer.phoneNumber,
      avatarUrl: avatarDataUri,
      note: _customer.note,
      lastVisit: _customer.lastVisit,
      measurements: _customer.measurements,
    );

    final result = await home_di.sl<CustomerRepository>().updateCustomer(updatedCustomer);
    if (!mounted) return;

    result.fold(
      (failure) {
        _showSnackBar('Không thể lưu ảnh đại diện');
      },
      (_) {
        setState(() {
          _customer = updatedCustomer;
        });
        _hasPersistedChanges = true;
        context.read<HomeBloc>().add(LoadRecentCustomers());
      },
    );

    await _reloadCustomerFromStorage();
  }

  Future<void> _removeAvatar() async {
    setState(() {
      _avatarBytes = null;
    });

    final updatedCustomer = Customer(
      id: _customer.id,
      name: _customer.name,
      phoneNumber: _customer.phoneNumber,
      avatarUrl: null,
      note: _customer.note,
      lastVisit: _customer.lastVisit,
      measurements: _customer.measurements,
    );

    final result = await home_di.sl<CustomerRepository>().updateCustomer(updatedCustomer);
    if (!mounted) return;

    result.fold(
      (failure) {
        _showSnackBar('Không thể xóa ảnh đại diện');
      },
      (_) {
        setState(() {
          _customer = updatedCustomer;
        });
        _hasPersistedChanges = true;
        context.read<HomeBloc>().add(LoadRecentCustomers());
      },
    );

    await _reloadCustomerFromStorage();
  }

  Future<void> _reloadCustomerFromStorage() async {
    if (_isLoadingCustomer) return;

    _isLoadingCustomer = true;
    final result = await home_di.sl<CustomerRepository>().getCustomerById(_customer.id);
    if (!mounted) {
      _isLoadingCustomer = false;
      return;
    }

    result.fold(
      (_) {
        _isLoadingCustomer = false;
      },
      (freshCustomer) {
        setState(() {
          _customer = freshCustomer;
          _noteController.text = freshCustomer.note ?? '';
          _syncMeasurementFields(_latestMeasurement(freshCustomer));
          _avatarBytes = null;
          _isLoadingCustomer = false;
        });
      },
    );
  }

  void _syncMeasurementFields(Measurement? latest) {
    final valuesByLabel = <String, String>{
      'NGỰC': _formatMetric(latest?.bust),
      'VÒNG EO': _formatMetric(latest?.waist),
      'VÒNG MÔNG': _formatMetric(latest?.hips),
      'VÒNG TÙNG': _formatMetric(_defaultSkirtRound(latest)),
      'HẠ ĐÁY': _formatMetric(latest?.hipDrop),
      'GỐI': _formatMetric(latest?.knee),
      'ỐNG': _formatMetric(latest?.legOpening),
      'DÀI ÁO': _formatMetric(latest?.shirtLength),
      'DÀI QUẦN': _formatMetric(latest?.pantsLength),
      'THUN': _formatMetric(latest?.elastic),
    };

    for (final field in _measurementFields) {
      field.controller.text = valuesByLabel[field.label] ?? '';
    }
  }
}

class _MeasurementFieldState {
  final String label;
  final TextEditingController controller;

  const _MeasurementFieldState({
    required this.label,
    required this.controller,
  });
}

class _MeasurementStatCard extends StatelessWidget {
  final _MeasurementFieldState item;
  final bool isEditing;

  const _MeasurementStatCard({
    required this.item,
    required this.isEditing,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textValue = item.controller.text.trim();
        final hasValue = textValue.isNotEmpty;
        final valueColor = _resolveValueColor(item.label, textValue);
        final cardHeight = constraints.maxHeight;
        final valueSize = (cardHeight * 0.34).clamp(24.0, 38.0);
        final unitSize = (valueSize * 0.38).clamp(10.0, 14.0);
        final labelSize = (cardHeight * 0.112).clamp(11.0, 13.0);

        final Widget valueWidget = isEditing
            ? Container(
                height: cardHeight * 0.38,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4F7),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: const Color(0xFFEFD5DF)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: item.controller,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: AppTextStyles.headlineMedium.copyWith(
                          color: valueColor,
                          fontWeight: FontWeight.w900,
                          fontSize: valueSize * 0.9,
                          height: 1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          hintText: '--',
                          hintStyle: AppTextStyles.headlineMedium.copyWith(
                            color: const Color(0xFFC39AA8),
                            fontWeight: FontWeight.w800,
                            fontSize: valueSize * 0.9,
                            height: 1,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'cm',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: const Color(0xFF574146).withValues(alpha: 0.58),
                        fontWeight: FontWeight.w600,
                        fontSize: unitSize,
                      ),
                    ),
                  ],
                ),
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    hasValue ? textValue : '--',
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: hasValue ? valueColor : const Color(0xFFC39AA8),
                      fontWeight: hasValue ? FontWeight.w900 : FontWeight.w800,
                      fontSize: valueSize,
                      height: 1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 2),
                  Padding(
                    padding: EdgeInsets.only(bottom: unitSize * 0.18),
                    child: Text(
                      'cm',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: const Color(0xFF574146).withValues(alpha: hasValue ? 0.56 : 0.42),
                        fontWeight: FontWeight.w500,
                        fontSize: unitSize,
                      ),
                    ),
                  ),
                ],
              );

        return Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 16, 14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFEFF),
            borderRadius: BorderRadius.circular(27),
            border: Border.all(color: const Color(0x33DDBFC5)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFAB2C5D).withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  item.label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: const Color(0xFF6B5A60),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    fontSize: labelSize,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(height: cardHeight * 0.08),
              valueWidget,
            ],
          ),
        );
      },
    );
  }

  Color _resolveValueColor(String label, String rawValue) {
    if (rawValue.isEmpty || rawValue == '--' || rawValue == '-') {
      return const Color(0xFFC39AA8);
    }

    final normalized = rawValue.replaceAll(',', '.');
    final value = double.tryParse(normalized);
    if (value == null) {
      return const Color(0xFFB01F64);
    }

    // Keep color transitions within the app concept: pink for primary body curves,
    // purple for structural/support metrics.
    const purpleMetrics = {'HẠ ĐÁY', 'GỐI', 'ỐNG', 'THUN'};
    if (purpleMetrics.contains(label)) {
      return const Color(0xFF6D4EA2);
    }

    if (label == 'DÀI ÁO' && value <= 80) {
      return const Color(0xFFB01F64);
    }

    return const Color(0xFFB01F64);
  }
}

class _AvatarActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _AvatarActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color = const Color(0xFF2A2225),
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFDF1F3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFECD7DD)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Text(
              title,
              style: AppTextStyles.bodyLarge.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaperLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFDCBCC6)
      ..strokeWidth = 1;

    const spacing = 32.0;
    var y = spacing;
    while (y < size.height) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      y += spacing;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
