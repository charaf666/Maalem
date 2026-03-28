import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/widgets/glass_card.dart';
import 'package:maalem/core/database/database_helper.dart';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import 'package:maalem/core/providers/app_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    // Already handled by providers with ref.watch(prefsProvider)
  }

  Future<void> _saveSetting(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is double) await prefs.setDouble(key, value);
    if (value is String) await prefs.setString(key, value);
    if (value is bool) await prefs.setBool(key, value);
  }

  Future<void> _exportData() async {
    try {
      final db = await DatabaseHelper().database;
      final workers = await db.query('workers');
      final workshops = await db.query('workshops');
      final attendance = await db.query('attendance');
      final advances = await db.query('advances');
      final expenses = await db.query('expenses');
      final payments = await db.query('client_payments');
      final tasks = await db.query('tasks');

      final data = {
        'export_date': DateTime.now().toIso8601String(),
        'workers': workers,
        'workshops': workshops,
        'attendance': attendance,
        'advances': advances,
        'expenses': expenses,
        'client_payments': payments,
        'tasks': tasks,
      };

      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/maalem_backup_${DateTime.now().millisecondsSinceEpoch}.json');
      await file.writeAsString(jsonEncode(data));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم التصدير بنجاح ✅\n${file.path}', style: GoogleFonts.tajawal()),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e', style: GoogleFonts.tajawal()), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final maalemWage = ref.watch(defaultMaalemWageProvider);
    final khaddamWage = ref.watch(defaultKhaddamWageProvider);
    final payday = ref.watch(paydayProvider);
    final appLock = ref.watch(appLockEnabledProvider);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'الإعدادات',
              style: GoogleFonts.tajawal(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 24),

            // Security
            _buildSectionTitle('🔒 الأمان'),
            GlassCard(
              padding: const EdgeInsets.all(4),
              child: SwitchListTile(
                title: Text('قفل التطبيق', style: GoogleFonts.tajawal(fontWeight: FontWeight.w600)),
                subtitle: Text('بصمة الإصبع أو رمز PIN', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
                value: appLock,
                activeThumbColor: AppColors.accentAmber,
                onChanged: (val) async {
                  ref.read(appLockEnabledProvider.notifier).state = val;
                  await _saveSetting('app_lock', val);
                },
              ),
            ),
            const SizedBox(height: 20),

            // Accounting
            _buildSectionTitle('💰 إعدادات الحساب'),
            GlassCard(
              child: Column(
                children: [
                  _WageSettingRow(
                    label: 'أجرة المعلم الافتراضية',
                    value: maalemWage,
                    onChanged: (val) async {
                      ref.read(defaultMaalemWageProvider.notifier).state = val;
                      await _saveSetting('default_maalem_wage', val);
                    },
                  ),
                  Divider(color: Colors.grey.shade200, height: 1),
                  _WageSettingRow(
                    label: 'أجرة الخدّام الافتراضية',
                    value: khaddamWage,
                    onChanged: (val) async {
                      ref.read(defaultKhaddamWageProvider.notifier).state = val;
                      await _saveSetting('default_khaddam_wage', val);
                    },
                  ),
                  Divider(color: Colors.grey.shade200, height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      title: Text('يوم الحساب', style: GoogleFonts.tajawal(fontWeight: FontWeight.w600)),
                      trailing: SegmentedButton<String>(
                        segments: [
                          ButtonSegment(value: 'saturday', label: Text('السبت', style: GoogleFonts.tajawal(fontSize: 12))),
                          ButtonSegment(value: 'friday', label: Text('الجمعة', style: GoogleFonts.tajawal(fontSize: 12))),
                        ],
                        selected: {payday},
                        onSelectionChanged: (val) async {
                          ref.read(paydayProvider.notifier).state = val.first;
                          await _saveSetting('payday', val.first);
                        },
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
                            if (states.contains(WidgetState.selected)) return AppColors.primaryIndigo;
                            return Colors.transparent;
                          }),
                          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
                            if (states.contains(WidgetState.selected)) return Colors.white;
                            return AppColors.textPrimary;
                          }),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Database
            _buildSectionTitle('💾 النسخ الاحتياطي'),
            GlassCard(
              child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppColors.successLight, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.upload_rounded, color: AppColors.success),
                    ),
                    title: Text('تصدير البيانات', style: GoogleFonts.tajawal(fontWeight: FontWeight.w600)),
                    subtitle: Text('JSON ملف', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
                    onTap: _exportData,
                  ),
                  Divider(color: Colors.grey.shade200, height: 1),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppColors.dangerLight, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.download_rounded, color: AppColors.danger),
                    ),
                    title: Text('استيراد البيانات', style: GoogleFonts.tajawal(fontWeight: FontWeight.w600)),
                    subtitle: Text('استرجاع من ملف', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('سيتم إضافة هذه الميزة في الإصدار القادم', style: GoogleFonts.tajawal()),
                          backgroundColor: AppColors.info,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // About
            _buildSectionTitle('ℹ️ حول التطبيق'),
            GlassCard(
              child: Column(
                children: [
                  ListTile(
                    title: Text('معلم', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, fontSize: 18)),
                    subtitle: Text('الإصدار 1.0.0', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
                    trailing: const Icon(Icons.brush_rounded, color: AppColors.accentAmber),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      ),
    );
  }
}

class _WageSettingRow extends StatelessWidget {
  final String label;
  final double value;
  final Function(double) onChanged;
  const _WageSettingRow({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: ListTile(
        title: Text(label, style: GoogleFonts.tajawal(fontWeight: FontWeight.w600)),
        trailing: SizedBox(
          width: 100,
          child: TextField(
            controller: TextEditingController(text: value.toStringAsFixed(0)),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              suffixText: 'د.م',
              suffixStyle: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary),
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            style: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
            keyboardType: TextInputType.number,
            onSubmitted: (val) {
              final parsed = double.tryParse(val);
              if (parsed != null) onChanged(parsed);
            },
          ),
        ),
      ),
    );
  }
}
