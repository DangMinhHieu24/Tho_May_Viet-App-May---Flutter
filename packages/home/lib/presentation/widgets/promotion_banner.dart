import 'package:flutter/material.dart';
import 'package:core/core.dart';
import 'package:image_picker/image_picker.dart';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'dart:typed_data';
import 'dart:convert';

class PromotionBanner extends StatefulWidget {
  const PromotionBanner({super.key});

  @override
  State<PromotionBanner> createState() => _PromotionBannerState();
}

class _PromotionBannerState extends State<PromotionBanner> {
  static const int _bannerDecodeWidth = 1280;
  static const String _boxName = 'promotion_banner_settings';

  static const String _defaultImageUrl =
  'https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?auto=format&fit=crop&w=1400&q=80';

  late String _imageUrl;
  Uint8List? _imageBytes;
  late String _subtitle;
  late String _title;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSavedData();
  }

  Future<void> _loadSavedData() async {
    try {
      final box = await Hive.openBox(_boxName);
      
      setState(() {
        _imageUrl = box.get('imageUrl', defaultValue: _defaultImageUrl) as String;
        _subtitle = box.get('subtitle', defaultValue: 'Sáng') as String;
        _title = box.get('title', defaultValue: 'Thanh Lịch Nhẹ Nhàng') as String;
        
        final imageBase64 = box.get('imageBase64') as String?;
        if (imageBase64 != null && imageBase64.isNotEmpty) {
          try {
            _imageBytes = base64Decode(imageBase64);
          } catch (_) {
            _imageBytes = null;
          }
        }
        
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _imageUrl = _defaultImageUrl;
        _subtitle = 'Sáng';
        _title = 'Thanh Lịch Nhẹ Nhàng';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveData() async {
    try {
      final box = await Hive.openBox(_boxName);
      await box.put('imageUrl', _imageUrl);
      await box.put('subtitle', _subtitle);
      await box.put('title', _title);
      
      if (_imageBytes != null) {
        final imageBase64 = base64Encode(_imageBytes!);
        await box.put('imageBase64', imageBase64);
      } else {
        await box.delete('imageBase64');
      }
    } catch (_) {
      // Ignore save errors
    }
  }

  Future<void> _openBannerEditor() async {
    final result = await showModalBottomSheet<_BannerEditResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _BannerEditorSheet(
          initialImageUrl: _imageUrl,
          initialImageBytes: _imageBytes,
          initialSubtitle: _subtitle,
          initialTitle: _title,
        );
      },
    );

    if (result == null) {
      return;
    }

    setState(() {
      _imageUrl = result.imageUrl;
      _imageBytes = result.imageBytes;
      _subtitle = result.subtitle;
      _title = result.title;
    });
    
    await _saveData();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        height: 180,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: Color(0xFFAB2C5D)),
        ),
      );
    }

    return GestureDetector(
      onTap: _openBannerEditor,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned.fill(
                child: _imageBytes != null
                    ? Image.memory(
                        _imageBytes!,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        filterQuality: FilterQuality.low,
                        cacheWidth: _bannerDecodeWidth,
                      )
                    : Image.network(
                        _imageUrl,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.low,
                        cacheWidth: _bannerDecodeWidth,
                      ),
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.7),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: -8,
                top: -8,
                child: Icon(
                  Icons.local_offer_rounded,
                  size: 68,
                  color: Colors.white.withOpacity(0.12),
                ),
              ),
              Positioned(
                right: 18,
                bottom: 18,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 30,
                  color: Colors.white.withOpacity(0.16),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _subtitle,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _title,
                      style: AppTextStyles.headlineMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 33 / 1.5,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.25),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.35),
                    ),
                  ),
                  child: const Icon(
                    Icons.edit_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BannerEditResult {
  final String imageUrl;
  final Uint8List? imageBytes;
  final String subtitle;
  final String title;

  const _BannerEditResult({
    required this.imageUrl,
    required this.imageBytes,
    required this.subtitle,
    required this.title,
  });
}

class _BannerEditorSheet extends StatefulWidget {
  final String initialImageUrl;
  final Uint8List? initialImageBytes;
  final String initialSubtitle;
  final String initialTitle;

  const _BannerEditorSheet({
    required this.initialImageUrl,
    required this.initialImageBytes,
    required this.initialSubtitle,
    required this.initialTitle,
  });

  @override
  State<_BannerEditorSheet> createState() => _BannerEditorSheetState();
}

class _BannerEditorSheetState extends State<_BannerEditorSheet> {
  static const double _pickerMaxWidth = 1280;
  static const double _pickerMaxHeight = 1280;

  final _picker = ImagePicker();

  late String _selectedImageUrl;
  Uint8List? _selectedImageBytes;
  late TextEditingController _subtitleController;
  late TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _selectedImageUrl = widget.initialImageUrl;
    _selectedImageBytes = widget.initialImageBytes;
    _subtitleController = TextEditingController(text: widget.initialSubtitle);
    _titleController = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _subtitleController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  void _apply() {
    final subtitle = _subtitleController.text.trim();
    final title = _titleController.text.trim();

    Navigator.of(context).pop(
      _BannerEditResult(
        imageUrl: _selectedImageUrl,
        imageBytes: _selectedImageBytes,
        subtitle: subtitle.isEmpty ? 'Phong cách' : subtitle,
        title: title.isEmpty ? 'Trang Phục Của Bạn' : title,
      ),
    );
  }

  Future<void> _pickImageFromDevice() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 78,
      maxWidth: _pickerMaxWidth,
      maxHeight: _pickerMaxHeight,
      requestFullMetadata: false,
    );

    if (file == null) {
      return;
    }

    final originalBytes = await file.readAsBytes();
    if (!mounted) {
      return;
    }

    final croppedBytes = await showDialog<Uint8List>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _InteractiveCropDialog(imageBytes: originalBytes);
      },
    );

    if (croppedBytes == null) {
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _selectedImageBytes = croppedBytes;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Colors.transparent,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8F8),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFAB2C5D).withOpacity(0.12),
              blurRadius: 30,
              offset: const Offset(0, -10),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDBFC5),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                height: 156,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFAB2C5D).withOpacity(0.12),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: _selectedImageBytes != null
                            ? Image.memory(
                                _selectedImageBytes!,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                                filterQuality: FilterQuality.low,
                                cacheWidth: 960,
                              )
                            : Image.network(
                                _selectedImageUrl,
                                fit: BoxFit.cover,
                                filterQuality: FilterQuality.low,
                                cacheWidth: 960,
                              ),
                      ),
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.72),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 14,
                        right: 14,
                        bottom: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _subtitleController.text.trim().isEmpty
                                  ? 'Dòng phụ'
                                  : _subtitleController.text.trim(),
                              style: AppTextStyles.labelSmall.copyWith(
                                color: Colors.white.withOpacity(0.84),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _titleController.text.trim().isEmpty
                                  ? 'Dòng chính'
                                  : _titleController.text.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.titleMedium.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _pickImageFromDevice,
                  icon: const Icon(Icons.photo_library_rounded, size: 18),
                  label: const Text('Chọn ảnh từ thiết bị'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF6D4EA2),
                    side: BorderSide(
                      color: const Color(0xFF6D4EA2).withOpacity(0.28),
                    ),
                    backgroundColor: const Color(0xFFFDF1F3),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _EditorInput(
                label: 'Dòng phụ',
                hint: 'Ví dụ: Cá tính',
                controller: _subtitleController,
              ),
              const SizedBox(height: 10),
              _EditorInput(
                label: 'Dòng chính',
                hint: 'Ví dụ: Nét Đẹp Riêng Của Bạn',
                controller: _titleController,
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _apply,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Áp dụng'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFAB2C5D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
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
}

class _InteractiveCropDialog extends StatefulWidget {
  final Uint8List imageBytes;

  const _InteractiveCropDialog({required this.imageBytes});

  @override
  State<_InteractiveCropDialog> createState() => _InteractiveCropDialogState();
}

class _InteractiveCropDialogState extends State<_InteractiveCropDialog> {
  final _controller = CropController();
  bool _isCropping = false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFFFFF8F8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Căn chỉnh vùng ảnh',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: const Color(0xFFAB2C5D),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _isCropping ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 420,
              width: 420,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Crop(
                  image: widget.imageBytes,
                  controller: _controller,
                  withCircleUi: false,
                  baseColor: const Color(0xFF1E1A1B),
                  maskColor: Colors.black.withOpacity(0.48),
                  initialSize: 0.88,
                  onCropped: (croppedData) {
                    if (!mounted) {
                      return;
                    }
                    Navigator.of(context).pop(croppedData);
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: _isCropping ? null : () => Navigator.of(context).pop(),
                    child: const Text('Hủy'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isCropping
                        ? null
                        : () {
                            setState(() {
                              _isCropping = true;
                            });
                            _controller.crop();
                          },
                    icon: const Icon(Icons.crop_rounded, size: 18),
                    label: Text(_isCropping ? 'Đang cắt...' : 'Dùng ảnh này'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFAB2C5D),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorInput extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;

  const _EditorInput({
    required this.label,
    required this.hint,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: const Color(0xFF574146),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: const Color(0xFF8A7176).withOpacity(0.7),
            ),
            filled: true,
            fillColor: const Color(0xFFFDF1F3),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: const Color(0xFFDDBFC5).withOpacity(0.8),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: const Color(0xFFDDBFC5).withOpacity(0.8),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Color(0xFFAB2C5D),
                width: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
