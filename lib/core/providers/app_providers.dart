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

// ===== Settings Providers =====
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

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
  }

  Future<void> updateWorker(Worker worker) async {
    await ref.read(workersDaoProvider).updateWorker(worker);
    state = AsyncData(
      (state.value ?? []).map((w) => w.id == worker.id ? worker : w).toList(),
    );
  }

  Future<void> deleteWorker(String id) async {
    await ref.read(workersDaoProvider).deleteWorker(id);
    state = AsyncData((state.value ?? []).where((w) => w.id != id).toList());
  }

  Future<void> toggleActive(String id) async {
    final workers = state.value ?? [];
    final worker = workers.firstWhere((w) => w.id == id);
    final updated = worker.copyWith(isActive: !worker.isActive);
    await ref.read(workersDaoProvider).updateWorker(updated);
    state = AsyncData(workers.map((w) => w.id == id ? updated : w).toList());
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
  }

  Future<void> updateWorkshop(Workshop workshop) async {
    await ref.read(workshopsDaoProvider).updateWorkshop(workshop);
    state = AsyncData(
      (state.value ?? []).map((w) => w.id == workshop.id ? workshop : w).toList(),
    );
  }

  Future<void> deleteWorkshop(String id) async {
    await ref.read(workshopsDaoProvider).deleteWorkshop(id);
    state = AsyncData((state.value ?? []).where((w) => w.id != id).toList());
  }

  Future<void> updateStatus(String id, WorkshopStatus status) async {
    await ref.read(workshopsDaoProvider).updateWorkshopStatus(id, status);
    final workshops = state.value ?? [];
    state = AsyncData(
      workshops.map((w) => w.id == id ? w.copyWith(status: status) : w).toList(),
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
  
  final targetWeekday = payday == 'friday' ? DateTime.friday : DateTime.saturday;
  
  // Calculate days until target weekday
  final daysUntil = (targetWeekday - now.weekday + 7) % 7;
  return daysUntil;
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

// Per-workshop financial breakdown for reports
final workshopProfitListProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return await ref.read(workshopsDaoProvider).getPerWorkshopProfitList();
});

// Worker career stats for profile screen
final workerCareerStatsProvider = FutureProvider.family<WorkerCareerStats, String>((ref, workerId) async {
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
    if (index != -1) {
      state = AsyncData(List.from(current)..[index] = attendance);
    } else {
      state = AsyncData([...current, attendance]);
    }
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
