import 'package:maalem/core/database/database_helper.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';
import 'package:maalem/features/workers/domain/worker.dart';

class TrackingDao {
  final DatabaseHelper _db;
  TrackingDao(this._db);

  // Attendance CRUD
  Future<void> insertAttendance(Attendance attendance) async {
    await _db.insert('attendance', attendance.toMap());
  }

  Future<void> upsertAttendance(Attendance attendance) async {
    // Check if attendance exists for this worker/workshop/date
    final existing = await _db.query(
      'attendance',
      where: 'worker_id = ? AND workshop_id = ? AND date = ?',
      whereArgs: [attendance.workerId, attendance.workshopId, attendance.date],
    );
    if (existing.isNotEmpty) {
      await _db.update(
        'attendance',
        {
          'status': attendance.status,
          'work_type': attendance.workType.name,
          'custom_wage': attendance.customWage,
        },
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    } else {
      await _db.insert('attendance', attendance.toMap());
    }
  }

  Future<List<Attendance>> getAttendanceForDate(String workshopId, String date) async {
    final maps = await _db.query(
      'attendance',
      where: 'workshop_id = ? AND date = ?',
      whereArgs: [workshopId, date],
    );
    return maps.map((m) => Attendance.fromMap(m)).toList();
  }

  Future<List<Attendance>> getAttendanceBetween(String workerId, String workshopId, String fromDate, String toDate) async {
    final maps = await _db.rawQuery(
      'SELECT * FROM attendance WHERE worker_id = ? AND workshop_id = ? AND date >= ? AND date <= ?',
      [workerId, workshopId, fromDate, toDate],
    );
    return maps.map((m) => Attendance.fromMap(m)).toList();
  }

  Future<List<Attendance>> getWorkshopAttendanceBetween(String workshopId, String fromDate, String toDate) async {
    final maps = await _db.rawQuery(
      'SELECT * FROM attendance WHERE workshop_id = ? AND date >= ? AND date <= ?',
      [workshopId, fromDate, toDate],
    );
    return maps.map((m) => Attendance.fromMap(m)).toList();
  }

  // Advances CRUD
  Future<void> insertAdvance(Advance advance) async {
    await _db.insert('advances', advance.toMap());
  }

  Future<void> upsertAdvance(Advance advance) async {
    // Check if advance exists for this worker/workshop/date
    final existing = await _db.query(
      'advances',
      where: 'worker_id = ? AND workshop_id = ? AND date = ?',
      whereArgs: [advance.workerId, advance.workshopId, advance.date],
    );

    if (advance.amount <= 0) {
      if (existing.isNotEmpty) {
        await _db.delete('advances', where: 'id = ?', whereArgs: [existing.first['id']]);
      }
      return;
    }

    if (existing.isNotEmpty) {
      await _db.update(
        'advances',
        {'amount': advance.amount},
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    } else {
      await _db.insert('advances', advance.toMap());
    }
  }

  Future<List<Advance>> getAdvancesForDate(String workshopId, String date) async {
    final maps = await _db.query(
      'advances',
      where: 'workshop_id = ? AND date = ?',
      whereArgs: [workshopId, date],
    );
    return maps.map((m) => Advance.fromMap(m)).toList();
  }

  Future<List<Advance>> getAdvancesBetween(String workerId, String workshopId, String fromDate, String toDate) async {
    final maps = await _db.rawQuery(
      'SELECT * FROM advances WHERE worker_id = ? AND workshop_id = ? AND date >= ? AND date <= ?',
      [workerId, workshopId, fromDate, toDate],
    );
    return maps.map((m) => Advance.fromMap(m)).toList();
  }

  Future<List<Advance>> getWorkshopAdvancesBetween(String workshopId, String fromDate, String toDate) async {
    final maps = await _db.rawQuery(
      'SELECT * FROM advances WHERE workshop_id = ? AND date >= ? AND date <= ?',
      [workshopId, fromDate, toDate],
    );
    return maps.map((m) => Advance.fromMap(m)).toList();
  }

  Future<void> deleteAdvance(String id) async {
    await _db.delete('advances', where: 'id = ?', whereArgs: [id]);
  }

  // Settlement
  Future<void> upsertSettlement(Settlement settlement) async {
    // Check if settlement already exists for this week (startDate matches approximately, or just by date string logic).
    // We can check if a settlement exists within the same week. A simple way is to check by worker, workshop, and the exact settlement date (or within 6 days).
    // Actually, to keep it simple, we'll check if there is a settlement for the exact same worker, workshop, and date > startDate of the week.
    // Wait, the UI only passes the exact same DateTime.now() if it's the exact same click. If they click later, it's a new date.
    // Let's check if there is a settlement within the last 5 days for this worker/workshop to consider it a duplicate for the same week.
    // Or better, we can query by `settlement_date >= ?` where ? is the start of the week.
    final startOfWeek = settlement.settlementDate.subtract(Duration(days: settlement.settlementDate.weekday - 1));
    final startOfWeekStr = startOfWeek.toIso8601String().substring(0, 10);
    
    final existing = await _db.rawQuery(
      'SELECT * FROM settlements WHERE worker_id = ? AND workshop_id = ? AND settlement_date >= ?',
      [settlement.workerId, settlement.workshopId, startOfWeekStr],
    );

    if (existing.isNotEmpty) {
      await _db.update(
        'settlements',
        settlement.toMap(),
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    } else {
      await _db.insert('settlements', settlement.toMap());
    }
  }

  Future<Settlement?> getLastSettlementBefore(String workerId, String workshopId, String beforeDate) async {
    final maps = await _db.rawQuery(
      'SELECT * FROM settlements WHERE worker_id = ? AND workshop_id = ? AND settlement_date < ? ORDER BY settlement_date DESC LIMIT 1',
      [workerId, workshopId, beforeDate],
    );
    if (maps.isEmpty) return null;
    return Settlement.fromMap(maps.first);
  }

  Future<Settlement?> getLastSettlement(String workerId, String workshopId) async {
    final maps = await _db.rawQuery(
      'SELECT * FROM settlements WHERE worker_id = ? AND workshop_id = ? ORDER BY settlement_date DESC LIMIT 1',
      [workerId, workshopId],
    );
    if (maps.isEmpty) return null;
    return Settlement.fromMap(maps.first);
  }

  // ===== PAYOUT ENGINE =====
  /// Calculate weekly payout for a worker in a workshop
  /// from [startDate] to [endDate] (inclusive, ISO8601 date strings)
  Future<PayoutSummary> calculatePayout({
    required Worker worker,
    required String workshopId,
    required String startDate,
    required String endDate,
  }) async {
    // Get attendance details with calculated daily payout
    final attendanceMaps = await _db.rawQuery(
      '''
      SELECT a.* FROM attendance a 
      WHERE a.worker_id = ? AND a.workshop_id = ? AND a.date >= ? AND a.date <= ?
      ''',
      [worker.id, workshopId, startDate, endDate],
    );

    double totalWageEarned = 0;
    double totalDaysWorked = 0;

    for (final map in attendanceMaps) {
      final att = Attendance.fromMap(map);
      totalDaysWorked += att.status;
      
      if (att.workType == WorkType.daily) {
        final wage = att.customWage ?? worker.defaultWage;
        totalWageEarned += (att.status * wage);
      } else {
        // Piecework (Contract/Atach)
        totalWageEarned += (att.status * (att.customWage ?? 0));
      }
    }

    // Get total advances
    final advanceResult = await _db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total_advances FROM advances WHERE worker_id = ? AND workshop_id = ? AND date >= ? AND date <= ?',
      [worker.id, workshopId, startDate, endDate],
    );
    final totalAdvances = (advanceResult.first['total_advances'] as num).toDouble();

    // Check for previous debt (negative netAmount from the last settlement before this week)
    double previousDebt = 0.0;
    final lastSettlement = await getLastSettlementBefore(worker.id, workshopId, startDate);
    if (lastSettlement != null && lastSettlement.netAmount < 0) {
      previousDebt = lastSettlement.netAmount.abs();
    }

    final netPayout = totalWageEarned - totalAdvances - previousDebt;

    return PayoutSummary(
      workerId: worker.id,
      workerName: worker.name,
      dailyWage: worker.defaultWage,
      totalDaysWorked: totalDaysWorked,
      totalWageEarned: totalWageEarned,
      totalAdvances: totalAdvances,
      previousDebt: previousDebt,
      netPayout: netPayout,
    );
  }

  // ===== FINANCIAL STATS =====
  Future<Map<String, double>> getFinancialStats({String? startDate, String? endDate, String? workshopId}) async {
    String attendanceWhere = '1=1';
    String advancesWhere = '1=1';
    List<dynamic> attArgs = [];
    List<dynamic> advArgs = [];
    
    if (workshopId != null && workshopId != 'all') {
      attendanceWhere += ' AND a.workshop_id = ?';
      advancesWhere += ' AND workshop_id = ?';
      attArgs.add(workshopId);
      advArgs.add(workshopId);
    }
    if (startDate != null) {
      attendanceWhere += ' AND a.date >= ?';
      advancesWhere += ' AND date >= ?';
      attArgs.add(startDate);
      advArgs.add(startDate);
    }
    if (endDate != null) {
      attendanceWhere += ' AND a.date <= ?';
      advancesWhere += ' AND date <= ?';
      attArgs.add(endDate);
      advArgs.add(endDate);
    }

    // Total Wages
    final wagesResult = await _db.rawQuery('''
      SELECT SUM(
        CASE 
          WHEN a.work_type = 'daily' THEN a.status * COALESCE(a.custom_wage, w.default_wage, 0)
          ELSE a.status * COALESCE(a.custom_wage, 0)
        END
      ) as total_wages 
      FROM attendance a
      LEFT JOIN workers w ON a.worker_id = w.id
      WHERE $attendanceWhere
    ''', attArgs);

    // Total Advances
    final advancesResult = await _db.rawQuery(
      'SELECT SUM(amount) as total_advances FROM advances WHERE $advancesWhere',
      advArgs
    );

    final totalWages = (wagesResult.first['total_wages'] as num?)?.toDouble() ?? 0.0;
    final totalAdvances = (advancesResult.first['total_advances'] as num?)?.toDouble() ?? 0.0;

    return {
      'total_wages': totalWages,
      'total_advances': totalAdvances,
    };
  }

  Future<List<Map<String, dynamic>>> getGlobalWorkerBalances() async {
    // This query calculates total earnings and total advances for each worker across all workshops and all time.
    return await _db.rawQuery('''
      SELECT 
        w.id, 
        w.name,
        COALESCE(att.total_wage, 0) as total_earned,
        COALESCE(adv.total_advance, 0) as total_advanced
      FROM workers w
      LEFT JOIN (
        SELECT 
          worker_id, 
          SUM(
            CASE 
              WHEN work_type = 'daily' THEN status * COALESCE(custom_wage, (SELECT default_wage FROM workers WHERE id = attendance.worker_id), 0)
              ELSE status * COALESCE(custom_wage, 0)
            END
          ) as total_wage
        FROM attendance
        GROUP BY worker_id
      ) att ON w.id = att.worker_id
      LEFT JOIN (
        SELECT worker_id, SUM(amount) as total_advance
        FROM advances
        GROUP BY worker_id
      ) adv ON w.id = adv.worker_id
      WHERE (COALESCE(att.total_wage, 0) - COALESCE(adv.total_advance, 0)) < 0
    ''');
  }

  // Get total active workers count for today
  Future<int> getTodayPresentCount() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final result = await _db.rawQuery(
      'SELECT COUNT(DISTINCT worker_id) as cnt FROM attendance WHERE date = ? AND status > 0',
      [today],
    );
    return (result.first['cnt'] as int?) ?? 0;
  }

  /// Get career stats for a specific worker across all workshops
  Future<Map<String, dynamic>> getWorkerCareerStats(String workerId) async {
    // Total days worked & total wages
    final attendanceResult = await _db.rawQuery('''
      SELECT 
        COALESCE(SUM(a.status), 0) as total_days,
        COALESCE(SUM(
          CASE 
            WHEN a.work_type = 'daily' THEN a.status * COALESCE(a.custom_wage, w.default_wage, 0)
            ELSE a.status * COALESCE(a.custom_wage, 0)
          END
        ), 0) as total_wages,
        COUNT(*) as total_records
      FROM attendance a
      LEFT JOIN workers w ON a.worker_id = w.id
      WHERE a.worker_id = ?
    ''', [workerId]);

    final totalDays = (attendanceResult.first['total_days'] as num).toDouble();
    final totalWages = (attendanceResult.first['total_wages'] as num).toDouble();
    final totalRecords = (attendanceResult.first['total_records'] as num).toDouble();

    // Total advances
    final advancesResult = await _db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM advances WHERE worker_id = ?',
      [workerId],
    );
    final totalAdvances = (advancesResult.first['total'] as num).toDouble();

    // Attendance rate: (days with status > 0) / total records
    final presentResult = await _db.rawQuery(
      'SELECT COUNT(*) as cnt FROM attendance WHERE worker_id = ? AND status > 0',
      [workerId],
    );
    final presentCount = (presentResult.first['cnt'] as num).toDouble();
    final attendanceRate = totalRecords > 0 ? (presentCount / totalRecords) * 100 : 0.0;

    // Per-workshop breakdown
    final workshopBreakdown = await _db.rawQuery('''
      SELECT 
        a.workshop_id,
        COALESCE(ws.title, 'ورشة غير محددة') as workshop_title,
        COALESCE(SUM(a.status), 0) as days_worked,
        COALESCE(SUM(
          CASE 
            WHEN a.work_type = 'daily' THEN a.status * COALESCE(a.custom_wage, w.default_wage, 0)
            ELSE a.status * COALESCE(a.custom_wage, 0)
          END
        ), 0) as total_earned
      FROM attendance a
      LEFT JOIN workers w ON a.worker_id = w.id
      LEFT JOIN workshops ws ON a.workshop_id = ws.id
      WHERE a.worker_id = ?
      GROUP BY a.workshop_id
    ''', [workerId]);

    final workshopHistory = <Map<String, dynamic>>[];
    for (final row in workshopBreakdown) {
      final wsId = row['workshop_id'] as String;
      final wsAdvResult = await _db.rawQuery(
        'SELECT COALESCE(SUM(amount), 0) as total FROM advances WHERE worker_id = ? AND workshop_id = ?',
        [workerId, wsId],
      );
      final wsAdvances = (wsAdvResult.first['total'] as num).toDouble();
      final wsEarned = (row['total_earned'] as num).toDouble();

      workshopHistory.add({
        'workshop_id': wsId,
        'workshop_title': row['workshop_title'],
        'days_worked': (row['days_worked'] as num).toDouble(),
        'total_earned': wsEarned,
        'total_advances': wsAdvances,
        'net_balance': wsEarned - wsAdvances,
      });
    }

    return {
      'total_days': totalDays,
      'total_wages': totalWages,
      'total_advances': totalAdvances,
      'net_balance': totalWages - totalAdvances,
      'attendance_rate': attendanceRate,
      'avg_daily_earning': totalDays > 0 ? totalWages / totalDays : 0.0,
      'workshop_history': workshopHistory,
    };
  }

  /// Removes any attendance or advances recorded for future dates
  Future<void> cleanupFutureData() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    await _db.delete('attendance', where: 'date > ?', whereArgs: [today]);
    await _db.delete('advances', where: 'date > ?', whereArgs: [today]);
  }
}
