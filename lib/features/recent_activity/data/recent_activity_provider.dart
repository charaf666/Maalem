import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/recent_activity/domain/activity_log.dart';
import 'package:uuid/uuid.dart';

class RecentActivityNotifier extends Notifier<List<ActivityLog>> {
  @override
  List<ActivityLog> build() {
    final prefs = ref.watch(prefsProvider);
    final strList = prefs.getStringList('recent_activities') ?? [];
    return strList.map((s) => ActivityLog.fromJson(jsonDecode(s))).toList();
  }

  void addLog({required String message, required IconData icon, required Color color}) {
    final newLog = ActivityLog(
      id: const Uuid().v4(),
      message: message,
      timestamp: DateTime.now(),
      icon: icon,
      color: color,
    );
    final updated = [newLog, ...state];
    if (updated.length > 20) updated.removeLast();
    
    state = updated;
    
    final prefs = ref.read(prefsProvider);
    prefs.setStringList('recent_activities', updated.map((l) => jsonEncode(l.toJson())).toList());
  }

  void clearLogs() {
    state = [];
    ref.read(prefsProvider).remove('recent_activities');
  }
}

final recentActivityProvider = NotifierProvider<RecentActivityNotifier, List<ActivityLog>>(RecentActivityNotifier.new);
