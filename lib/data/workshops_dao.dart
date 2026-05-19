import 'package:maalem/core/database/database_helper.dart';
import 'package:maalem/features/chantiers/domain/chantier.dart';

class WorkshopsDao {
  final DatabaseHelper _db;
  WorkshopsDao(this._db);

  // Workshop CRUD
  Future<void> insertWorkshop(Workshop workshop) async {
    await _db.insert('workshops', workshop.toMap());
  }

  Future<List<Workshop>> getAllWorkshops() async {
    final maps = await _db.query('workshops', where: 'id != ?', whereArgs: ['none'], orderBy: 'created_at DESC');
    return maps.map((m) => Workshop.fromMap(m)).toList();
  }

  Future<List<Workshop>> getActiveWorkshops() async {
    final maps = await _db.query('workshops', where: 'status = ? AND id != ?', whereArgs: ['active', 'none'], orderBy: 'created_at DESC');
    return maps.map((m) => Workshop.fromMap(m)).toList();
  }

  Future<Workshop?> getWorkshopById(String id) async {
    final maps = await _db.query('workshops', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Workshop.fromMap(maps.first);
  }

  Future<void> updateWorkshop(Workshop workshop) async {
    await _db.update('workshops', workshop.toMap(), where: 'id = ?', whereArgs: [workshop.id]);
  }

  Future<void> deleteWorkshop(String id) async {
    await _db.delete('workshops', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateWorkshopStatus(String id, WorkshopStatus status) async {
    await _db.update('workshops', {'status': status.name}, where: 'id = ?', whereArgs: [id]);
  }

  // Expenses CRUD
  Future<void> insertExpense(Expense expense) async {
    await _db.insert('expenses', expense.toMap());
  }

  Future<List<Expense>> getExpensesForWorkshop(String workshopId) async {
    final maps = await _db.query('expenses', where: 'workshop_id = ?', whereArgs: [workshopId], orderBy: 'date DESC');
    return maps.map((m) => Expense.fromMap(m)).toList();
  }

  Future<void> deleteExpense(String id) async {
    await _db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getTotalExpenses(String workshopId) async {
    final result = await _db.rawQuery(
      'SELECT SUM(quantity * price) as total FROM expenses WHERE workshop_id = ?',
      [workshopId],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  // Client Payments CRUD
  Future<void> insertPayment(ClientPayment payment) async {
    await _db.insert('client_payments', payment.toMap());
  }

  Future<List<ClientPayment>> getPaymentsForWorkshop(String workshopId) async {
    final maps = await _db.query('client_payments', where: 'workshop_id = ?', whereArgs: [workshopId], orderBy: 'date DESC');
    return maps.map((m) => ClientPayment.fromMap(m)).toList();
  }

  Future<void> deletePayment(String id) async {
    await _db.delete('client_payments', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getTotalPayments(String workshopId) async {
    final result = await _db.rawQuery(
      'SELECT SUM(amount_received) as total FROM client_payments WHERE workshop_id = ?',
      [workshopId],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  // Tasks CRUD
  Future<void> insertTask(WorkshopTask task) async {
    await _db.insert('tasks', task.toMap());
  }

  Future<List<WorkshopTask>> getTasksForWorkshop(String workshopId) async {
    final maps = await _db.query('tasks', where: 'workshop_id = ?', whereArgs: [workshopId], orderBy: 'due_date ASC');
    return maps.map((m) => WorkshopTask.fromMap(m)).toList();
  }

  Future<void> toggleTaskComplete(String id, bool isCompleted) async {
    await _db.update('tasks', {'is_completed': isCompleted ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteTask(String id) async {
    await _db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<WorkshopTask>> getOverdueTasks() async {
    final now = DateTime.now().toIso8601String();
    final maps = await _db.rawQuery(
      'SELECT * FROM tasks WHERE is_completed = 0 AND due_date < ? ORDER BY due_date ASC',
      [now],
    );
    return maps.map((m) => WorkshopTask.fromMap(m)).toList();
  }

  Future<List<WorkshopTask>> getAllPendingTasks() async {
    final maps = await _db.query('tasks', where: 'is_completed = 0', orderBy: 'due_date ASC');
    return maps.map((m) => WorkshopTask.fromMap(m)).toList();
  }

  // Get total active workshop count
  Future<int> getActiveWorkshopCount() async {
    final result = await _db.rawQuery("SELECT COUNT(*) as cnt FROM workshops WHERE status = 'active' AND id != 'none'");
    return (result.first['cnt'] as int?) ?? 0;
  }

  Future<Map<String, double>> getGlobalFinancialSummary({String? startDate, String? endDate, String? workshopId}) async {
    String whereClause = '1=1';
    List<dynamic> args = [];
    
    if (workshopId != null && workshopId != 'all') {
      whereClause += ' AND workshop_id = ?';
      args.add(workshopId);
    }
    if (startDate != null) {
      whereClause += ' AND date >= ?';
      args.add(startDate);
    }
    if (endDate != null) {
      whereClause += ' AND date <= ?';
      args.add(endDate);
    }

    final expensesResult = await _db.rawQuery('SELECT SUM(quantity * price) as total FROM expenses WHERE $whereClause', args);
    final paymentsResult = await _db.rawQuery('SELECT SUM(amount_received) as total FROM client_payments WHERE $whereClause', args);
    
    return {
      'total_materials': (expensesResult.first['total'] as num?)?.toDouble() ?? 0.0,
      'total_payments': (paymentsResult.first['total'] as num?)?.toDouble() ?? 0.0,
    };
  }

  /// Returns financial breakdown for a specific workshop (all-time)
  Future<Map<String, double>> getWorkshopFinancialBreakdown(String workshopId) async {
    final payments = await getTotalPayments(workshopId);
    final expenses = await getTotalExpenses(workshopId);
    return {
      'total_payments': payments,
      'total_expenses': expenses,
    };
  }

  /// Returns per-workshop profit/loss list for all workshops
  Future<List<Map<String, dynamic>>> getPerWorkshopProfitList() async {
    final workshops = await getAllWorkshops();
    final results = <Map<String, dynamic>>[];

    for (final w in workshops) {
      // Total client payments
      final paymentsResult = await _db.rawQuery(
        'SELECT COALESCE(SUM(amount_received), 0) as total FROM client_payments WHERE workshop_id = ?',
        [w.id],
      );
      final totalPayments = (paymentsResult.first['total'] as num).toDouble();

      // Total expenses (materials)
      final expensesResult = await _db.rawQuery(
        'SELECT COALESCE(SUM(quantity * price), 0) as total FROM expenses WHERE workshop_id = ?',
        [w.id],
      );
      final totalExpenses = (expensesResult.first['total'] as num).toDouble();

      // Total wages paid (from attendance + worker default_wage)
      final wagesResult = await _db.rawQuery('''
        SELECT COALESCE(SUM(
          CASE 
            WHEN a.work_type = 'daily' THEN a.status * COALESCE(a.custom_wage, w.default_wage, 0)
            ELSE a.status * COALESCE(a.custom_wage, 0)
          END
        ), 0) as total_wages
        FROM attendance a
        LEFT JOIN workers w ON a.worker_id = w.id
        WHERE a.workshop_id = ?
      ''', [w.id]);
      final totalWages = (wagesResult.first['total_wages'] as num).toDouble();

      // Total advances given
      final advancesResult = await _db.rawQuery(
        'SELECT COALESCE(SUM(amount), 0) as total FROM advances WHERE workshop_id = ?',
        [w.id],
      );
      final totalAdvances = (advancesResult.first['total'] as num).toDouble();

      // Liquid Balance = payments - (expenses + advances)
      final liquidBalance = totalPayments - (totalExpenses + totalAdvances);

      results.add({
        'id': w.id,
        'title': w.title,
        'status': w.status.name,
        'total_payments': totalPayments,
        'total_expenses': totalExpenses,
        'total_wages': totalWages,
        'total_advances': totalAdvances,
        'liquid_balance': liquidBalance,
      });
    }

    return results;
  }
}
