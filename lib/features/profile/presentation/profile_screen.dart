import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/features/profile/data/profile_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _workshopController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _nameController.text = profile.name == 'المعلم' ? '' : profile.name;
    _workshopController.text = profile.workshopName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _workshopController.dispose();
    super.dispose();
  }

  Future<void> _pickAndCropImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    
    if (pickedFile != null) {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'قص الصورة',
            toolbarColor: AppColors.primaryIndigo,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'قص الصورة',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
          ),
        ],
      );

      if (croppedFile != null) {
        ref.read(profileProvider.notifier).updateProfile(imagePath: croppedFile.path);
      }
    }
  }

  Future<void> _saveProfile() async {
    final profile = ref.read(profileProvider);
    final name = _nameController.text.trim().isEmpty ? 'المعلم' : _nameController.text.trim();
    final workshop = _workshopController.text.trim();
    
    // 1. Detect if any changes were made
    if (name == profile.name && workshop == profile.workshopName) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.info_outline_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Text('لم تقم بإجراء أي تغييرات لحفظها', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
          backgroundColor: const Color(0xFF64748B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        )
      );
      return;
    }

    setState(() => _isSaving = true);
    HapticFeedback.mediumImpact();

    // 2. Simulated "Premium" delay to feel the system working
    await Future.delayed(const Duration(milliseconds: 800));
    
    await ref.read(profileProvider.notifier).updateProfile(
      name: name,
      workshopName: workshop,
    );
    
    if (mounted) {
      setState(() => _isSaving = false);
      HapticFeedback.heavyImpact();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Text('تم تحديث ملفك الشخصي بنجاح', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        )
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('الملف الشخصي', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // ─── Avatar ──────────────────────────────────────────────────
            GestureDetector(
              onTap: _pickAndCropImage,
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE2E8F0), width: 3),
                      boxShadow: [
                        BoxShadow(color: AppColors.primaryIndigo.withValues(alpha: 0.1), blurRadius: 20, offset: const Offset(0, 10)),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(60),
                      child: profile.imagePath.isNotEmpty
                          ? Image.file(File(profile.imagePath), fit: BoxFit.cover)
                          : const Center(
                              child: Icon(Icons.shield_rounded, size: 60, color: AppColors.primaryIndigo),
                            ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryIndigo,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ─── Fields ──────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الاسم الشخصي', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w800, color: const Color(0xFF64748B))),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'أدخل اسمك...',
                      hintStyle: GoogleFonts.tajawal(color: Colors.black26),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, color: const Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 20),
                  Text('اسم الورشة / المقاولة (اختياري)', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w800, color: const Color(0xFF64748B))),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _workshopController,
                    decoration: InputDecoration(
                      hintText: 'مثال: ورشة الإبداع...',
                      hintStyle: GoogleFonts.tajawal(color: Colors.black26),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, color: const Color(0xFF1E293B)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // ─── Save Button ─────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryIndigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                  disabledBackgroundColor: AppColors.primaryIndigo.withValues(alpha: 0.6),
                ),
                child: _isSaving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text('حفظ التغييرات', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
