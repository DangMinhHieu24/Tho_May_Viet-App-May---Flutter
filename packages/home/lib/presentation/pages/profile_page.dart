import 'dart:convert';
import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const String _profileBoxName = 'user_profile_box';
  static const String _profileKey = 'main_profile';

  final _nameController = TextEditingController();
  final _noteController = TextEditingController();
  final _picker = ImagePicker();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isPickingAvatar = false;
  String? _avatarBase64;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<Box<dynamic>> _openProfileBox() async {
    if (Hive.isBoxOpen(_profileBoxName)) {
      return Hive.box<dynamic>(_profileBoxName);
    }
    return Hive.openBox<dynamic>(_profileBoxName);
  }

  Future<void> _loadProfile() async {
    try {
      final box = await _openProfileBox();
      final raw = box.get(_profileKey);
      final data = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};

      if (!mounted) {
        return;
      }

      setState(() {
        _nameController.text = (data['name'] as String?) ?? 'Chủ tiệm Mh-Studio';
        _noteController.text = (data['note'] as String?) ?? '';
        _avatarBase64 = data['avatarBase64'] as String?;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
      });
      _showMessage('Không thể tải hồ sơ. Bạn vẫn có thể nhập và lưu lại mới.');
    }
  }

  Future<void> _pickAvatar() async {
    setState(() {
      _isPickingAvatar = true;
    });

    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1400,
      );

      if (file == null) {
        return;
      }

      final bytes = await file.readAsBytes();
      if (!mounted) {
        return;
      }

      setState(() {
        _avatarBase64 = base64Encode(bytes);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isPickingAvatar = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_isSaving) {
      return;
    }

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showMessage('Vui lòng nhập tên hiển thị');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final box = await _openProfileBox();
      await box.put(_profileKey, {
        'name': name,
        'note': _noteController.text.trim(),
        'avatarBase64': _avatarBase64,
      });

      if (!mounted) {
        return;
      }
      _showMessage('Đã lưu hồ sơ cá nhân');
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage('Không thể lưu hồ sơ. Vui lòng thử lại.');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 80),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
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
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hồ sơ cá nhân',
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: const Color(0xFFB01F64),
                      fontWeight: FontWeight.w800,
                      fontSize: 32,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tùy chỉnh thông tin quản lý tiệm và nhận diện cá nhân.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: const Color(0xFF7E6870),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildProfileHero(),
                  const SizedBox(height: 16),
                  _buildInfoCard(),
                  const SizedBox(height: 16),
                  _buildNoteCard(),
                  const SizedBox(height: 18),
                  _buildSaveButton(),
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
        top: -90,
        right: -60,
        child: Container(
          width: 250,
          height: 250,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Color(0x30D94884), Color(0x00FFFFFF)],
            ),
          ),
        ),
      ),
      Positioned(
        bottom: -120,
        left: -80,
        child: Container(
          width: 280,
          height: 280,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Color(0x206D4EA2), Color(0x00FFFFFF)],
            ),
          ),
        ),
      ),
      Positioned(
        top: 180,
        right: 16,
        child: Icon(
          Icons.auto_awesome_rounded,
          size: 34,
          color: const Color(0xFFB01F64).withValues(alpha: 0.12),
        ),
      ),
      Positioned(
        top: 340,
        left: -4,
        child: Icon(
          Icons.content_cut_rounded,
          size: 28,
          color: const Color(0xFF6D4EA2).withValues(alpha: 0.1),
        ),
      ),
      Positioned(
        bottom: 180,
        right: 8,
        child: Icon(
          Icons.straighten_rounded,
          size: 26,
          color: const Color(0xFFB01F64).withValues(alpha: 0.1),
        ),
      ),
    ];
  }

  Widget _buildProfileHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCFD),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF0DCE4), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14B01F64),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildAvatar(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _nameController.text.trim().isEmpty
                      ? 'Chủ tiệm Lụa Đào'
                      : _nameController.text.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleLarge.copyWith(
                    color: const Color(0xFF2D2428),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Chủ tài khoản',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: const Color(0xFF8A7178),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _isPickingAvatar ? null : _pickAvatar,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB01F64),
                    side: const BorderSide(color: Color(0xFFE9C8D7)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  icon: _isPickingAvatar
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.camera_alt_rounded, size: 16),
                  label: const Text('Đổi ảnh đại diện'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    final provider = _avatarProvider();

    return Container(
      width: 90,
      height: 90,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFFF06292), Color(0xFFAB2C5D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB01F64).withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: CircleAvatar(
        backgroundColor: const Color(0xFFFFF0F5),
        backgroundImage: provider,
        child: provider == null
            ? const Icon(
                Icons.person_rounded,
                size: 46,
                color: Color(0xFFB01F64),
              )
            : null,
      ),
    );
  }

  ImageProvider<Object>? _avatarProvider() {
    final raw = _avatarBase64;
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final bytes = base64Decode(raw);
      return MemoryImage(Uint8List.fromList(bytes));
    } catch (_) {
      return null;
    }
  }

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCFD),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF0DCE4), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(Icons.manage_accounts_rounded, 'THÔNG TIN QUẢN LÝ'),
          const SizedBox(height: 12),
          _buildInput(
            controller: _nameController,
            label: 'Tên hiển thị',
            hint: 'Ví dụ: Nguyễn Minh',
            icon: Icons.badge_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCFD),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF0DCE4), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(Icons.edit_note_rounded, 'GIỚI THIỆU NGẮN'),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            maxLines: 4,
            style: AppTextStyles.bodyMedium.copyWith(
              color: const Color(0xFF3A2D32),
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              hintText: 'Bạn có thể ghi mô tả ngắn về phong cách may, thời gian làm việc...',
              hintStyle: AppTextStyles.bodyMedium.copyWith(
                color: const Color(0xFFB099A3),
                fontWeight: FontWeight.w600,
              ),
              filled: true,
              fillColor: const Color(0xFFFFF5F9),
              contentPadding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFEFD6E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFEFD6E1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFB01F64), width: 1.2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: const LinearGradient(
            colors: [Color(0xFFB92162), Color(0xFFD94884)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: const [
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
            onTap: _isSaving ? null : _saveProfile,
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
                    _isSaving ? 'Đang lưu...' : 'Lưu thay đổi',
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
    );
  }

  Widget _buildSectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 21, color: const Color(0xFFB01F64)),
        const SizedBox(width: 10),
        Text(
          title,
          style: AppTextStyles.titleMedium.copyWith(
            color: const Color(0xFF3A2D32),
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(
            color: const Color(0xFF7A4E5E),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: (_) {
            setState(() {});
          },
          style: AppTextStyles.bodyMedium.copyWith(
            color: const Color(0xFF2A2225),
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFFB01F64), size: 20),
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
}
