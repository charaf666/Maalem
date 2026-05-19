import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';

/// BackupService — Single-file auto-backup system.
///
/// Strategy:
/// • One fixed file: `<app-docs>/maalem_backup.maalem`
/// • This file is overwritten automatically on every significant DB change
///   by calling [autoSave].
/// • The user can [shareBackup] at any time to send this file via WhatsApp, etc.
/// • [restoreFromFile] lets the user pick a .maalem file and replace the live DB.
class BackupService {
  static const _dbName       = 'maalem.db';
  static const _backupName   = 'maalem_backup.maalem';

  // ─── Paths ───────────────────────────────────────────────────────────────────

  static Future<String> _getDbPath() async {
    final dir = await getDatabasesPath();
    return p.join(dir, _dbName);
  }

  /// Always the same backup file — no timestamps, no extra files.
  static Future<File> _getBackupFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, _backupName));
  }

  // ─── Auto-save (called silently on every write) ───────────────────────────────

  /// Silently copies the live DB → the fixed backup file.
  /// Call this after every insert / update / delete.
  static Future<void> autoSave() async {
    try {
      final srcPath = await _getDbPath();
      final src     = File(srcPath);
      if (!await src.exists()) return;

      final dest = await _getBackupFile();
      await src.copy(dest.path);
      debugPrint('[Backup] Auto-saved → ${dest.path}');
    } catch (e) {
      // Never crash the app on a background save
      debugPrint('[Backup] Auto-save error: $e');
    }
  }

  // ─── Manual share ─────────────────────────────────────────────────────────────

  /// Shares the fixed backup file so the user can save it externally.
  static Future<void> shareBackup() async {
    // Ensure backup is up-to-date before sharing
    await autoSave();

    final backup = await _getBackupFile();
    if (!await backup.exists()) {
      throw Exception('لا توجد نسخة احتياطية بعد. الرجاء الانتظار...');
    }

    final now   = DateTime.now();
    final stamp = DateFormat('dd-MM-yyyy').format(now);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(backup.path)],
        text:  'نسخة احتياطية من تطبيق معلم — $stamp',
      ),
    );
  }

  // ─── Status ───────────────────────────────────────────────────────────────────

  /// Returns info about the current backup file (exists? size? last modified?).
  static Future<Map<String, dynamic>> getBackupInfo() async {
    final backup = await _getBackupFile();
    if (!await backup.exists()) {
      return {'exists': false};
    }

    final stat   = await backup.stat();
    final sizeMB = (await backup.length()) / 1024;
    return {
      'exists':       true,
      'lastModified': stat.modified,
      'sizeKB':       sizeMB.toStringAsFixed(1),
      'path':         backup.path,
    };
  }

  // ─── Restore ──────────────────────────────────────────────────────────────────

  /// Opens a file picker, validates the chosen file, then replaces the live DB.
  /// Returns true on success, false if the user cancelled.
  static Future<bool> restoreFromFile() async {
    final result = await FilePicker.platform.pickFiles(
      type:          FileType.any,
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return false;

    final pickedPath = result.files.single.path;
    if (pickedPath == null) return false;

    // ── Validate file ────────────────────────────────────────────────────────
    final fileName = p.basename(pickedPath).toLowerCase();
    if (!fileName.contains('maalem')) {
      throw Exception(
        'الملف المحدد ليس نسخة احتياطية من معلم.\n'
        'يرجى اختيار ملف اسمه يحتوي على كلمة "maalem".',
      );
    }

    // Verify SQLite magic header (first 15 bytes = "SQLite format 3")
    final f      = File(pickedPath);
    final bytes  = await f.openRead(0, 16).first;
    final header = String.fromCharCodes(bytes.take(15));
    if (!header.startsWith('SQLite format 3')) {
      throw Exception('الملف تالف أو ليس قاعدة بيانات صحيحة.');
    }

    // ── Replace live DB ──────────────────────────────────────────────────────
    final dbPath = await _getDbPath();
    await f.copy(dbPath);

    return true;
  }
}
