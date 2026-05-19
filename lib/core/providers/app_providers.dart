import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maalem/core/database/database_helper.dart';
import 'package:maalem/data/workers_dao.dart';
import 'package:maalem/data/workshops_dao.dart';
import 'package:maalem/data/tracking_dao.dart';
import 'package:maalem/features/workers/domain/worker.dart';
import 'package:maalem/features/chantiers/domain/chantier.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';
import 'package:maalem/core/utils/date_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maalem/features/recent_activity/data/recent_activity_provider.dart';

// ===== Settings Providers =====
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

final themeModeProvider = StateProvider<ThemeMode>((ref) {
  final prefs = ref.watch(prefsProvider);
  final isDark = prefs.getBool('is_dark_mode') ?? false;
  return isDark ? ThemeMode.dark : ThemeMode.light;
});

final defaultMaalemWageProvider = StateProvider<double>((ref) {
  final prefs = ref.watch(prefsProvider);
  return prefs.getDouble('default_maalem_wage') ?? 150.0;
});

final defaultKhaddamWageProvider = StateProvider<double>((ref) {
  final prefs = ref.watch(prefsProvider);
  return prefs.getDouble('default_khaddam_wage') ?? 100.0;
});

final paydayProvider = StateProvider<String>((ref) {
  final prefs = ref.watch(prefsProvider);
  return prefs.getString('payday') ?? 'saturday';
});

final appLockEnabledProvider = StateProvider<bool>((ref) {
  final prefs = ref.watch(prefsProvider);
  return prefs.getBool('app_lock') ?? false;
});

final settlementCycleProvider = StateProvider<String>((ref) {
  final prefs = ref.watch(prefsProvider);
  return prefs.getString('settlement_cycle') ?? 'weekly';
});

// ===== Database & DAO Providers =====
final databaseProvider = Provider<DatabaseHelper>((ref) => DatabaseHelper());
final workersDaoProvider = Provider<WorkersDao>((ref) => WorkersDao(ref.read(databaseProvider)));
final workshopsDaoProvider = Provider<WorkshopsDao>((ref) => WorkshopsDao(ref.read(databaseProvider)));
final trackingDaoProvider = Provider<TrackingDao>((ref) => TrackingDao(ref.read(databaseProvider)));

// ===== Workers Providers =====
final workersListProvider = AsyncNotifierProvider<WorkersListNotifier, List<Worker>>(WorkersListNotifier.new);

class WorkersListNotifier extends AsyncNotifier<List<Worker>> {
  @override
  Future<List<Worker>> build() async {
    return await ref.read(workersDaoProvider).getAllWorkers();
  }

  Future<void> addWorker(Worker worker) async {
    await ref.read(workersDaoProvider).insertWorker(worker);
    state = AsyncData([...state.value ?? [], worker]);
    
    ref.read(recentActivityProvider.notifier).addLog(
      message: 'تمت إضافة العامل ${worker.name}',
      icon: Icons.person_add_rounded,
      color: const Color(0xFF4361EE),
    );
  }

  Future<void> updateWorker(Worker worker) async {
    await ref.read(workersDaoProvider).updateWorker(worker);
    state = AsyncData(
      (state.value ?? []).map((w) => w.id == worker.id ? worker : w).toList(),
    );

    ref.read(recentActivityProvider.notifier).addLog(
      message: 'تم تعديل بيانات العامل ${worker.name}',
      icon: Icons.edit_rounded,
      color: const Color(0xFFF59E0B),
    );
  }

  Future<void> deleteWorker(String id) async {
    final workers = state.value ?? [];
    final worker = workers.firstWhere((w) => w.id == id);
    
    await ref.read(workersDaoProvider).deleteWorker(id);
    state = AsyncData(workers.where((w) => w.id != id).toList());

    ref.read(recentActivityProvider.notifier).addLog(
      message: 'تم حذف العامل ${worker.name}',
      icon: Icons.person_remove_rounded,
      color: const Color(0xFFEF4444),
    );
  }

  Future<void> toggleActive(String id) async {
    final workers = state.value ?? [];
    final worker = workers.firstWhere((w) => w.id == id);
    final updated = worker.copyWith(isActive: !worker.isActive);
    await ref.read(workersDaoProvider).updateWorker(updated);
    state = AsyncData(workers.map((w) => w.id == id ? updated : w).toList());

    final statusStr = updated.isActive ? 'تنشيط' : 'إيقاف';
    ref.read(recentActivityProvider.notifier).addLog(
      message: 'تم $statusStr العامل ${worker.name}',
      icon: updated.isActive ? Icons.play_circle_filled_rounded : Icons.pause_circle_filled_rounded,
      color: updated.isActive ? const Color(0xFF10B981) : const Color(0xFF6E7191),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = AsyncData(await ref.read(workersDaoProvider).getAllWorkers());
  }
}

// ===== Workshops Providers =====
final workshopsListProvider = AsyncNotifierProvider<WorkshopsListNotifier, List<Workshop>>(WorkshopsListNotifier.new);

class WorkshopsListNotifier extends AsyncNotifier<List<Workshop>> {
  @override
  Future<List<Workshop>> build() async {
    return await ref.read(workshopsDaoProvider).getAllWorkshops();
  }

  Future<void> addWorkshop(Workshop workshop) async {
    await ref.read(workshopsDaoProvider).insertWorkshop(workshop);
    state = AsyncData([workshop, ...state.value ?? []]);

    ref.read(recentActivityProvider.notifier).addLog(
      message: 'تم إنشاء ورشة جديدة: ${workshop.title}',
      icon: Icons.business_center_rounded,
      color: const Color(0xFF4361EE),
    );
  }

  Future<void> updateWorkshop(Workshop workshop) async {
    await ref.read(workshopsDaoProvider).updateWorkshop(workshop);
    state = AsyncData(
      (state.value ?? []).map((w) => w.id == workshop.id ? workshop : w).toList(),
    );

    ref.read(recentActivityProvider.notifier).addLog(
      message: 'تم تعديل بيانات ورشة ${workshop.title}',
      icon: Icons.edit_rounded,
      color: const Color(0xFFF59E0B),
    );
  }

  Future<void> deleteWorkshop(String id) async {
    final workshops = state.value ?? [];
    final workshop = workshops.firstWhere((w) => w.id == id);

    await ref.read(workshopsDaoProvider).deleteWorkshop(id);
    state = AsyncData(workshops.where((w) => w.id != id).toList());

    ref.read(recentActivityProvider.notifier).addLog(
      message: 'تم حذف ورشة ${workshop.title}',
      icon: Icons.delete_forever_rounded,
      color: const Color(0xFFEF4444),
    );
  }

  Future<void> updateStatus(String id, WorkshopStatus status) async {
    await ref.read(workshopsDaoProvider).updateWorkshopStatus(id, status);
    final workshops = state.value ?? [];
    final workshop = workshops.firstWhere((w) => w.id == id);
    
    state = AsyncData(
      workshops.map((w) => w.id == id ? w.copyWith(status: status) : w).toList(),
    );

    String statusStr = 'غير معروف';
    if (status == WorkshopStatus.active) statusStr = 'نشطة';
    if (status == WorkshopStatus.finished) statusStr = 'مكتملة';
    if (status == WorkshopStatus.paused) statusStr = 'متوقفة';

    ref.read(recentActivityProvider.notifier).addLog(
      message: 'تغيرت حالة ورشة ${workshop.title} إلى $statusStr',
      icon: Icons.published_with_changes_rounded,
      color: const Color(0xFF10B981),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = AsyncData(await ref.read(workshopsDaoProvider).getAllWorkshops());
  }
}

// Workers assigned to a specific workshop
final workshopWorkersProvider = FutureProvider.family<List<Worker>, String>((ref, workshopId) async {
  return await ref.read(workersDaoProvider).getWorkersForWorkshop(workshopId);
});

// Workers NOT assigned to a workshop (for assignment UI)
final availableWorkersProvider = FutureProvider.family<List<Worker>, String>((ref, workshopId) async {
  return await ref.read(workersDaoProvider).getWorkersNotInWorkshop(workshopId);
});

// Expenses for a workshop
final workshopExpensesProvider = FutureProvider.family<List<Expense>, String>((ref, workshopId) async {
  return await ref.read(workshopsDaoProvider).getExpensesForWorkshop(workshopId);
});

// Payments for a workshop
final workshopPaymentsProvider = FutureProvider.family<List<ClientPayment>, String>((ref, workshopId) async {
  return await ref.read(workshopsDaoProvider).getPaymentsForWorkshop(workshopId);
});

// Tasks for a workshop
final workshopTasksProvider = FutureProvider.family<List<WorkshopTask>, String>((ref, workshopId) async {
  ref.watch(dataRevisionProvider);
  return await ref.read(workshopsDaoProvider).getTasksForWorkshop(workshopId);
});

// ===== Dashboard Stats (Reactive) =====
final activeWorkshopCountProvider = Provider<int>((ref) {
  final workshops = ref.watch(workshopsListProvider).value ?? [];
  return workshops.where((w) => w.status == WorkshopStatus.active).length;
});

final totalWorkersCountProvider = Provider<int>((ref) {
  final workers = ref.watch(workersListProvider).value ?? [];
  return workers.length;
});

final todayPresentCountProvider = FutureProvider<int>((ref) async {
  return await ref.read(trackingDaoProvider).getTodayPresentCount();
});

final overdueTasksProvider = FutureProvider<List<WorkshopTask>>((ref) async {
  return await ref.read(workshopsDaoProvider).getOverdueTasks();
});

// Countdown to selected payday
final countdownToPaydayProvider = Provider<int>((ref) {
  final now = DateTime.now();
  final payday = ref.watch(paydayProvider);
  final cycle = ref.watch(settlementCycleProvider);
  
  if (cycle == 'weekly') {
    final targetWeekday = payday == 'friday' ? DateTime.friday : DateTime.saturday;
    final daysUntil = (targetWeekday - now.weekday + 7) % 7;
    return daysUntil;
  } else if (cycle == 'biweekly') {
    // Pay on 15th and 1st of month
    if (now.day <= 15) {
      return 15 - now.day;
    } else {
      final lastDayOfMonth = DateTime(now.year, now.month + 1, 0).day;
      return (lastDayOfMonth - now.day) + 1; // Days to 1st
    }
  } else if (cycle == 'monthly') {
    // Pay on 1st of next month
    final lastDayOfMonth = DateTime(now.year, now.month + 1, 0).day;
    return (lastDayOfMonth - now.day) + 1;
  }
  
  return 0;
});

final reportPeriodProvider = StateProvider<ReportPeriod>((ref) => ReportPeriod.today);
final reportWorkshopIdProvider = StateProvider<String?>((ref) => 'all');

final financialSummaryProvider = FutureProvider<FinancialSummary>((ref) async {
  final period = ref.watch(reportPeriodProvider);
  final workshopId = ref.watch(reportWorkshopIdProvider);
  
  final range = AppDateUtils.getRange(period);
  
  final trackingDao = ref.read(trackingDaoProvider);
  final workshopsDao = ref.read(workshopsDaoProvider);
  
  final labor = await trackingDao.getFinancialStats(
    startDate: range.$1, 
    endDate: range.$2, 
    workshopId: workshopId
  );
  final business = await workshopsDao.getGlobalFinancialSummary(
    startDate: range.$1, 
    endDate: range.$2, 
    workshopId: workshopId
  );
  
  return FinancialSummary(
    totalWages: labor['total_wages'] ?? 0,
    totalAdvances: labor['total_advances'] ?? 0,
    totalMaterials: business['total_materials'] ?? 0,
    totalPayments: business['total_payments'] ?? 0,
  );
});

final dashboardWeeklyFinancesProvider = FutureProvider<({double wages, double advances})>((ref) async {
  ref.watch(dataRevisionProvider);
  final range = AppDateUtils.getRange(ReportPeriod.week);
  final trackingDao = ref.read(trackingDaoProvider);
  final labor = await trackingDao.getFinancialStats(
    startDate: range.$1, 
    endDate: range.$2, 
    workshopId: 'all'
  );
  return (
    wages: (labor['total_wages'] as num? ?? 0.0).toDouble(),
    advances: (labor['total_advances'] as num? ?? 0.0).toDouble(),
  );
});

final workerDebtsProvider = FutureProvider<List<({String name, double debt})>>((ref) async {
  final trackingDao = ref.read(trackingDaoProvider);
  // Get workers where total_advanced > total_earned (Global/All-Time)
  final results = await trackingDao.getGlobalWorkerBalances();
  
  return results.map((row) {
    final name = row['name'] as String;
    final earned = (row['total_earned'] as num).toDouble();
    final advanced = (row['total_advanced'] as num).toDouble();
    return (name: name, debt: advanced - earned);
  }).toList();
});

// ===== Tracking Providers =====

// Per-workshop profit list for reports
final workshopProfitListProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return await ref.read(workshopsDaoProvider).getPerWorkshopProfitList();
});

// Pending tasks provider for dashboard
final pendingTasksProvider = FutureProvider<List<WorkshopTask>>((ref) async {
  ref.watch(dataRevisionProvider);
  return await ref.read(workshopsDaoProvider).getAllPendingTasks();
});

// Worker career stats for profile screen
final workerCareerStatsProvider = FutureProvider.family<WorkerCareerStats, String>((ref, workerId) async {
  // Refresh when data changes
  ref.watch(dataRevisionProvider);
  final raw = await ref.read(trackingDaoProvider).getWorkerCareerStats(workerId);
  final historyRaw = raw['workshop_history'] as List<Map<String, dynamic>>;

  return WorkerCareerStats(
    totalDaysWorked: (raw['total_days'] as num).toDouble(),
    totalWagesEarned: (raw['total_wages'] as num).toDouble(),
    totalAdvancesTaken: (raw['total_advances'] as num).toDouble(),
    netBalance: (raw['net_balance'] as num).toDouble(),
    attendanceRate: (raw['attendance_rate'] as num).toDouble(),
    avgDailyEarning: (raw['avg_daily_earning'] as num).toDouble(),
    workshopHistory: historyRaw.map((h) => WorkshopHistoryItem(
      workshopId: h['workshop_id'] as String,
      workshopTitle: h['workshop_title'] as String,
      daysWorked: (h['days_worked'] as num).toDouble(),
      totalEarned: (h['total_earned'] as num).toDouble(),
      totalAdvances: (h['total_advances'] as num).toDouble(),
      netBalance: (h['net_balance'] as num).toDouble(),
    )).toList(),
  );
});

// ===== Tracking Providers =====

final dataRevisionProvider = StateProvider<int>((ref) => 0);

final attendanceForDateProvider = AsyncNotifierProvider.family<AttendanceForDateNotifier, List<Attendance>, ({String workshopId, String date})>(AttendanceForDateNotifier.new);

class AttendanceForDateNotifier extends FamilyAsyncNotifier<List<Attendance>, ({String workshopId, String date})> {
  @override
  Future<List<Attendance>> build(({String workshopId, String date}) arg) async {
    return await ref.read(trackingDaoProvider).getAttendanceForDate(arg.workshopId, arg.date);
  }

  Future<void> upsertAttendance(Attendance attendance) async {
    await ref.read(trackingDaoProvider).upsertAttendance(attendance);
    ref.read(dataRevisionProvider.notifier).state++; // Signal data change
    final current = state.value ?? [];
    final index = current.indexWhere((a) => a.workerId == attendance.workerId);
    double prevStatus = 0.0;
    if (index != -1) {
      prevStatus = current[index].status;
      state = AsyncData(List.from(current)..[index] = attendance);
    } else {
      state = AsyncData([...current, attendance]);
    }
    
    // Log Activity
    try {
      final workers = await ref.read(workersDaoProvider).getAllWorkers();
      final name = workers.firstWhere((w) => w.id == attendance.workerId).name;
      
      final newStatus = attendance.status;
      if (prevStatus != newStatus) {
        String msg = '';
        IconData icon = Icons.info_rounded;
        Color color = Colors.blue;

        if (prevStatus == 0.0 && newStatus == 1.0) {
           msg = 'تم تسجيل حضور العامل $name';
           icon = Icons.check_circle_rounded;
           color = const Color(0xFF10B981);
        } else if (prevStatus == 0.0 && newStatus == 0.5) {
           msg = 'تم تسجيل نصف يوم للعامل $name';
           icon = Icons.timelapse_rounded;
           color = const Color(0xFFF59E0B);
        } else if (prevStatus == 1.0 && newStatus == 0.0) {
           msg = 'تم إلغاء حضور العامل $name';
           icon = Icons.cancel_rounded;
           color = const Color(0xFFEF4444);
        } else if (prevStatus == 1.0 && newStatus == 0.5) {
           msg = 'تم تغيير حضور $name من يوم كامل إلى نصف يوم';
           icon = Icons.timelapse_rounded;
           color = const Color(0xFFF59E0B);
        } else if (prevStatus == 0.5 && newStatus == 1.0) {
           msg = 'تم تغيير حضور $name من نصف يوم إلى يوم كامل';
           icon = Icons.check_circle_rounded;
           color = const Color(0xFF10B981);
        } else if (prevStatus == 0.5 && newStatus == 0.0) {
           msg = 'تم إلغاء نصف يوم للعامل $name';
           icon = Icons.cancel_rounded;
           color = const Color(0xFFEF4444);
        }

        if (msg.isNotEmpty) {
           ref.read(recentActivityProvider.notifier).addLog(
             message: msg,
             icon: icon,
             color: color,
           );
        }
      }
    } catch (_) {}
  }

  Future<void> markAllPresent(List<Worker> workers) async {
    final dateStr = arg.date;
    final workshopId = arg.workshopId;
    final dao = ref.read(trackingDaoProvider);
    final updated = <Attendance>[];
    for (final worker in workers) {
      final att = Attendance(workerId: worker.id, workshopId: workshopId, date: dateStr, status: 1.0, workType: WorkType.daily);
      await dao.upsertAttendance(att);
      updated.add(att);
    }
    ref.read(dataRevisionProvider.notifier).state++; // Signal change
    state = AsyncData(updated);

    // Log Activity
    ref.read(recentActivityProvider.notifier).addLog(
      message: 'تم تسجيل حضور ${workers.length} عمال دفعة واحدة',
      icon: Icons.groups_rounded,
      color: const Color(0xFF10B981),
    );
  }
}

final advancesForDateProvider = AsyncNotifierProvider.family<AdvancesForDateNotifier, List<Advance>, ({String workshopId, String date})>(AdvancesForDateNotifier.new);

class AdvancesForDateNotifier extends FamilyAsyncNotifier<List<Advance>, ({String workshopId, String date})> {
  @override
  Future<List<Advance>> build(({String workshopId, String date}) arg) async {
    return await ref.read(trackingDaoProvider).getAdvancesForDate(arg.workshopId, arg.date);
  }

  Future<void> upsertAdvance(Advance advance) async {
    await ref.read(trackingDaoProvider).upsertAdvance(advance);
    ref.read(dataRevisionProvider.notifier).state++; // Signal change
    final current = state.value ?? [];
    final index = current.indexWhere((a) => a.workerId == advance.workerId);
    if (advance.amount <= 0) {
      if (index != -1) state = AsyncData(current.where((a) => a.workerId != advance.workerId).toList());
    } else {
      if (index != -1) {
        state = AsyncData(List.from(current)..[index] = advance);
      } else {
        state = AsyncData([...current, advance]);
      }
      
      // Log Activity
      try {
        final workers = await ref.read(workersDaoProvider).getAllWorkers();
        final name = workers.firstWhere((w) => w.id == advance.workerId).name;
        ref.read(recentActivityProvider.notifier).addLog(
          message: 'استلم $name تسبيقاً بقيمة ${advance.amount.toStringAsFixed(0)} درهم',
          icon: Icons.payments_rounded,
          color: const Color(0xFFF59E0B),
        );
      } catch (_) {}
    }
  }
}

// Visibility of the bottom navigation bar (Floating Dock)
final bottomNavVisibleProvider = StateProvider<bool>((ref) => true);

// Weekly attendance lookup
final weeklyAttendanceProvider = FutureProvider.family<Map<String, List<Attendance>>, ({String workshopId, String startDate, String endDate})>((ref, arg) async {
  final dao = ref.watch(trackingDaoProvider);
  // Ensure we refresh when simple records change
  ref.watch(dataRevisionProvider);
  
  final allRecords = await dao.getWorkshopAttendanceBetween(arg.workshopId, arg.startDate, arg.endDate);
  
  final grouped = <String, List<Attendance>>{};
  for (final rec in allRecords) {
    grouped.putIfAbsent(rec.workerId, () => []).add(rec);
  }
  return grouped;
});

// Weekly advances lookup
final weeklyAdvancesProvider = FutureProvider.family<Map<String, List<Advance>>, ({String workshopId, String startDate, String endDate})>((ref, arg) async {
  final dao = ref.watch(trackingDaoProvider);
  ref.watch(dataRevisionProvider);
  
  final allRecords = await dao.getWorkshopAdvancesBetween(arg.workshopId, arg.startDate, arg.endDate);
  
  final grouped = <String, List<Advance>>{};
  for (final rec in allRecords) {
    grouped.putIfAbsent(rec.workerId, () => []).add(rec);
  }
  return grouped;
});

// Weekly Settlement Provider
final weeklySettlementProvider = FutureProvider.family<List<PayoutSummary>, ({String workshopId, String startDate, String endDate})>((ref, arg) async {
  final dao = ref.watch(trackingDaoProvider);
  ref.watch(dataRevisionProvider);
  
  final workers = arg.workshopId == 'none' 
    ? await ref.watch(workersListProvider.future)
    : await ref.watch(workshopWorkersProvider(arg.workshopId).future);
    
  final payouts = <PayoutSummary>[];
  for (final worker in workers) {
    payouts.add(await dao.calculatePayout(worker: worker, workshopId: arg.workshopId, startDate: arg.startDate, endDate: arg.endDate));
  }
  return payouts;
});
