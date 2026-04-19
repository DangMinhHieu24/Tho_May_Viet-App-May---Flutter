import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:core/core.dart';

import '../../di/injection.dart' as home_di;
import '../../domain/entities/customer.dart';
import '../../domain/entities/measurement.dart';
import '../../domain/repositories/customer_repository.dart';
import '../../domain/repositories/measurement_repository.dart';

class AddCustomerPage extends StatefulWidget {
  const AddCustomerPage({super.key});

  @override
  State<AddCustomerPage> createState() => _AddCustomerPageState();
}

class _AddCustomerPageState extends State<AddCustomerPage> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _noteController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  final Map<String, TextEditingController> _measurementControllers = {
    'DÀI ÁO': TextEditingController(),
    'DÀI QUẦN': TextEditingController(),
    'NGỰC': TextEditingController(),
    'HẠ ĐÁY': TextEditingController(),
    'VÒNG TÙNG': TextEditingController(),
    'VÒNG MÔNG': TextEditingController(),
    'THUN': TextEditingController(),
    'GỐI': TextEditingController(),
    'VÒNG EO': TextEditingController(),
    'ỐNG': TextEditingController(),
  };

  Uint8List? _avatarBytes;
  bool _isSaving = false;
  bool _isPickingAvatar = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    for (final controller in _measurementControllers.values) {
      controller.dispose();
    }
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
      backgroundColor: const Color(0xFFFFF5F9),
      body: Stack(
        children: [
          Positioned(
            top: -120,
            right: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x30F06292), Color(0x00FFFFFF)],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            left: -90,
            child: Container(
              width: 280,
              height: 280,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x24AB2C5D), Color(0x00FFFFFF)],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(context),
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                      children: [
                        _buildAvatarSection(),
                        const SizedBox(height: 18),
                        _buildSectionCard(
                          watermarkIcon: Icons.badge_rounded,
                          child: Column(
                            children: [
                              _buildInput(
                                controller: _nameController,
                                label: 'Tên khách hàng',
                                hint: 'Nhập tên khách hàng',
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Vui lòng nhập tên khách hàng';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              _buildInput(
                                controller: _phoneController,
                                label: 'Số điện thoại',
                                hint: 'Ví dụ: 0901234567',
                                keyboardType: TextInputType.phone,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        _buildSectionCard(
                          watermarkIcon: Icons.straighten_rounded,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildMeasurementHeader(),
                              const SizedBox(height: 12),
                              GridView.builder(
                                itemCount: _measurementControllers.length,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  mainAxisExtent: 108,
                                ),
                                itemBuilder: (context, index) {
                                  final label = _measurementControllers.keys.elementAt(index);
                                  final controller = _measurementControllers[label]!;
                                  return _MeasurementInputCard(
                                    label: label,
                                    controller: controller,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        _buildSectionCard(
                          watermarkIcon: Icons.edit_note_rounded,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionTitle('GHI CHÚ'),
                              const SizedBox(height: 14),
                              _buildInput(
                                controller: _noteController,
                                label: '',
                                hint: 'Ghi chú nhanh cho khách hàng (không bắt buộc)',
                                maxLines: 4,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 54,
                          child: Opacity(
                            opacity: _isSaving ? 0.88 : 1,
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
                                  onTap: _isSaving ? null : _saveCustomer,
                                  splashColor: const Color(0xFFFFFFFF).withValues(alpha: 0.14),
                                  highlightColor: const Color(0xFFFFFFFF).withValues(alpha: 0.06),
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
                                            : const Icon(
                                                Icons.person_add_alt_1_rounded,
                                                size: 20,
                                                color: Colors.white,
                                              ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _isSaving ? 'Đang lưu...' : 'Tạo khách hàng',
                                          style: AppTextStyles.labelLarge.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 18,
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

  Widget _buildSectionCard({required Widget child, IconData? watermarkIcon}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCFE),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF0D8E3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14AB2C5D),
            blurRadius: 14,
            offset: Offset(0, 7),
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
                size: 42,
                color: const Color(0xFFB01F64).withValues(alpha: 0.08),
              ),
            ),
          child,
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCFE).withValues(alpha: 0.94),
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
            onPressed: () => Navigator.of(context).pop(false),
            splashRadius: 22,
            icon: const Icon(
              Icons.chevron_left_rounded,
              size: 30,
              color: Color(0xFFAB2C5D),
            ),
          ),
          Expanded(
            child: Text(
              'Thêm Khách Hàng',
              textAlign: TextAlign.center,
              style: AppTextStyles.titleLarge.copyWith(
                color: const Color(0xFF201A1C),
                fontWeight: FontWeight.w700,
                fontSize: 30 / 1.25,
              ),
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _buildAvatarSection() {
    return _buildSectionCard(
      watermarkIcon: Icons.photo_camera_rounded,
      child: Center(
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: 148,
              height: 148,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [Color(0x44F49AB6), Color(0x00FFFFFF)],
                ),
                border: Border.all(color: const Color(0x33AB2C5D), width: 1.4),
              ),
            ),
            Container(
              width: 128,
              height: 128,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFD9E6), Color(0xFFF8C8D9)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFAB2C5D).withValues(alpha: 0.18),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 58,
                backgroundColor: const Color(0xFFFCECF2),
                backgroundImage: _avatarBytes != null ? MemoryImage(_avatarBytes!) : null,
                child: _avatarBytes == null
                    ? const Icon(Icons.person_rounded, size: 44, color: Color(0xFFAB2C5D))
                    : null,
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: _isPickingAvatar ? null : _pickAvatar,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFAB2C5D),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: _isPickingAvatar
                      ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    final hasLabel = label.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasLabel) ...[
          Text(
            label,
            style: AppTextStyles.labelMedium.copyWith(
              color: const Color(0xFF7A4E5E),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
        ],
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: AppTextStyles.bodyMedium.copyWith(color: const Color(0xFF2A2225)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.bodyMedium.copyWith(
              color: const Color(0xFF9A7584).withValues(alpha: 0.76),
            ),
            filled: true,
            fillColor: const Color(0xFFFFF3F8),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFEECFDA)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFEECFDA)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFB01F64), width: 1.4),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMeasurementHeader() {
    return Row(
      children: [
        const Icon(
          Icons.straighten_rounded,
          size: 17,
          color: Color(0xFFAB2C5D),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Thông số đo',
            style: AppTextStyles.titleMedium.copyWith(
              color: const Color(0xFF2F1F26),
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
        ),
        Text(
          'ĐƠN VỊ: CM',
          style: AppTextStyles.labelSmall.copyWith(
            color: const Color(0xFFB34777),
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            fontSize: 10,
          ),
        ),
      ],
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
            letterSpacing: 3.4,
          ),
        ),
      ],
    );
  }

  Future<void> _pickAvatar() async {
    setState(() {
      _isPickingAvatar = true;
    });

    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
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
    } finally {
      if (mounted) {
        setState(() {
          _isPickingAvatar = false;
        });
      }
    }
  }

  Future<void> _saveCustomer() async {
    debugPrint('[AddCustomer] _saveCustomer called');
    
    if (!_formKey.currentState!.validate()) {
      debugPrint('[AddCustomer] Form validation failed');
      return;
    }

    debugPrint('[AddCustomer] Form validation passed');
    final parsedMeasurements = _collectMeasurements();
    final hasAnyMeasurement = parsedMeasurements.values.any((value) => value != null);
    debugPrint('[AddCustomer] Has any measurement: $hasAnyMeasurement');
    debugPrint('[AddCustomer] Measurements: $parsedMeasurements');

    setState(() {
      _isSaving = true;
    });

    final phone = _phoneController.text.trim();
    final note = _noteController.text.trim();
    final customer = Customer(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      phoneNumber: phone.isEmpty ? null : phone,
      avatarUrl: _avatarBytes == null ? null : 'data:image/jpeg;base64,${base64Encode(_avatarBytes!)}',
      note: note.isEmpty ? null : note,
      lastVisit: DateTime.now(),
      measurements: const [],
    );

    debugPrint('[AddCustomer] Customer created: ${customer.name}, id: ${customer.id}');
    debugPrint('[AddCustomer] Calling addCustomer repository');
    
    final result = await home_di.sl<CustomerRepository>().addCustomer(customer);
    if (!mounted) {
      debugPrint('[AddCustomer] Widget not mounted after addCustomer');
      return;
    }

    setState(() {
      _isSaving = false;
    });

    result.fold(
      (failure) {
        debugPrint('[AddCustomer] Failed to add customer: ${failure.message}');
        _showSnackBar('Không thể tạo khách hàng. Vui lòng thử lại.');
      },
      (_) async {
        debugPrint('[AddCustomer] Customer added successfully');
        
        if (hasAnyMeasurement) {
          debugPrint('[AddCustomer] Adding measurements');
          final measurement = Measurement(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            customerId: customer.id,
            bust: parsedMeasurements['NGỰC'] ?? 0,
            waist: parsedMeasurements['VÒNG EO'] ?? 0,
            hips: parsedMeasurements['VÒNG MÔNG'] ?? 0,
            skirtRound: parsedMeasurements['VÒNG TÙNG'],
            hipDrop: parsedMeasurements['HẠ ĐÁY'] ?? 0,
            knee: parsedMeasurements['GỐI'],
            legOpening: parsedMeasurements['ỐNG'],
            shirtLength: parsedMeasurements['DÀI ÁO'],
            pantsLength: parsedMeasurements['DÀI QUẦN'],
            elastic: parsedMeasurements['THUN'],
            createdAt: DateTime.now(),
          );

          debugPrint('[AddCustomer] Calling addMeasurement repository');
          final measurementResult = await home_di.sl<MeasurementRepository>().addMeasurement(measurement);
          if (!mounted) {
            debugPrint('[AddCustomer] Widget not mounted after addMeasurement');
            return;
          }

          measurementResult.fold(
            (failure) {
              debugPrint('[AddCustomer] Failed to add measurement: ${failure.message}');
              _showSnackBar('Khách hàng đã tạo nhưng chưa lưu được số đo.');
            },
            (_) {
              debugPrint('[AddCustomer] Measurement added successfully');
            },
          );
        } else {
          debugPrint('[AddCustomer] No measurements to add');
        }

        if (!mounted) {
          debugPrint('[AddCustomer] Widget not mounted before pop');
          return;
        }
        
        debugPrint('[AddCustomer] Popping with result true');
        Navigator.of(context).pop(true);
      },
    );
  }

  Map<String, double?> _collectMeasurements() {
    return {
      'DÀI ÁO': _parseOptional(_measurementControllers['DÀI ÁO']!.text),
      'DÀI QUẦN': _parseOptional(_measurementControllers['DÀI QUẦN']!.text),
      'NGỰC': _parseOptional(_measurementControllers['NGỰC']!.text),
      'HẠ ĐÁY': _parseOptional(_measurementControllers['HẠ ĐÁY']!.text),
      'VÒNG TÙNG': _parseOptional(_measurementControllers['VÒNG TÙNG']!.text),
      'VÒNG MÔNG': _parseOptional(_measurementControllers['VÒNG MÔNG']!.text),
      'THUN': _parseOptional(_measurementControllers['THUN']!.text),
      'GỐI': _parseOptional(_measurementControllers['GỐI']!.text),
      'VÒNG EO': _parseOptional(_measurementControllers['VÒNG EO']!.text),
      'ỐNG': _parseOptional(_measurementControllers['ỐNG']!.text),
    };
  }

  double? _parseOptional(String raw) {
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
}

class _MeasurementInputCard extends StatelessWidget {
  final String label;
  final TextEditingController controller;

  const _MeasurementInputCard({
    required this.label,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final textValue = controller.text.trim();
    final hasValue = textValue.isNotEmpty;
    final valueColor = _resolveValueColor(label, textValue);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFDFF), Color(0xFFFFF6FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEFD3DE)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x17AB2C5D),
            blurRadius: 9,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: const Color(0xFF7A4D5E),
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 7),
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF2F8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8CAD6)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textAlignVertical: TextAlignVertical.center,
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: hasValue ? valueColor : const Color(0xFFBF95A8),
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                      height: 1.05,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: Colors.transparent,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      hintText: 'Nhập',
                      hintStyle: AppTextStyles.bodyMedium.copyWith(
                        color: const Color(0xFFC39EAF),
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        height: 1.05,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'cm',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: const Color(0xFF6F4E5A).withValues(alpha: 0.6),
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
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

  Color _resolveValueColor(String label, String rawValue) {
    if (rawValue.isEmpty || rawValue == '--' || rawValue == '-') {
      return const Color(0xFFC39AA8);
    }

    const purpleMetrics = {'HẠ ĐÁY', 'GỐI', 'ỐNG', 'THUN'};
    if (purpleMetrics.contains(label)) {
      return const Color(0xFF8C3A6A);
    }

    return const Color(0xFFB01F64);
  }
}
