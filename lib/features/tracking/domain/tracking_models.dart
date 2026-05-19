import 'package:uuid/uuid.dart';

enum WorkType { daily, piecework }

class Attendance {
  final String id;
  final String workerId;
  final String workshopId;
  final String date; // ISO8601 date string (yyyy-MM-dd)
  final double status; // 1.0 = Full, 0.5 = Half, 0.0 = Absent
  final WorkType workType;
  final double? customWage;

  Attendance({
    String? id,
    required this.workerId,
    required this.workshopId,
    required this.date,
    this.status = 1.0,
    this.workType = WorkType.daily,
    this.customWage,
  }) : id = id ?? const Uuid().v4();

  Attendance copyWith({double? status, WorkType? workType, double? customWage}) {
    return Attendance(
      id: id,
      workerId: workerId,
      workshopId: workshopId,
      date: date,
      status: status ?? this.status,
      workType: workType ?? this.workType,
      customWage: customWage ?? this.customWage,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'worker_id': workerId,
      'workshop_id': workshopId,
      'date': date,
      'status': status,
      'work_type': workType.name,
      'custom_wage': customWage,
    };
  }

  factory Attendance.fromMap(Map<String, dynamic> map) {
    return Attendance(
      id: map['id'] as String,
      workerId: map['worker_id'] as String,
      workshopId: map['workshop_id'] as String,
      date: map['date'] as String,
      status: (map['status'] as num).toDouble(),
      workType: WorkType.values.byName(map['work_type'] as String? ?? 'daily'),
      customWage: (map['custom_wage'] as num?)?.toDouble(),
    );
  }

  String get statusLabel {
    if (status == 1.0) return 'حاضر';
    if (status == 0.5) return 'نصف يوم';
    return 'غائب';
  }
}

class Advance {
  final String id;
  final String workerId;
  final String workshopId;
  final double amount;
  final String date; // ISO8601

  Advance({
    String? id,
    required this.workerId,
    required this.workshopId,
    required this.amount,
    required this.date,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'worker_id': workerId,
      'workshop_id': workshopId,
      'amount': amount,
      'date': date,
    };
  }

  factory Advance.fromMap(Map<String, dynamic> map) {
    return Advance(
      id: map['id'] as String,
      workerId: map['worker_id'] as String,
      workshopId: map['workshop_id'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: map['date'] as String,
    );
  }
}

class Settlement {
  final String id;
  final String workerId;
  final String workshopId;
  final DateTime settlementDate;
  final double totalWage;
  final double totalAdvances;
  final double netAmount;

  Settlement({
    String? id,
    required this.workerId,
    required this.workshopId,
    required this.settlementDate,
    required this.totalWage,
    required this.totalAdvances,
    required this.netAmount,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'worker_id': workerId,
      'workshop_id': workshopId,
      'settlement_date': settlementDate.toIso8601String(),
      'total_wage': totalWage,
      'total_advances': totalAdvances,
      'net_amount': netAmount,
    };
  }

  factory Settlement.fromMap(Map<String, dynamic> map) {
    return Settlement(
      id: map['id'] as String,
      workerId: map['worker_id'] as String,
      workshopId: map['workshop_id'] as String,
      settlementDate: DateTime.parse(map['settlement_date'] as String),
      totalWage: (map['total_wage'] as num).toDouble(),
      totalAdvances: (map['total_advances'] as num).toDouble(),
      netAmount: (map['net_amount'] as num).toDouble(),
    );
  }
}

/// Payout calculation result for a single worker in a period
class PayoutSummary {
  final String workerId;
  final String workerName;
  final double dailyWage;
  final double totalDaysWorked;
  final double totalWageEarned;
  final double totalAdvances;
  final double previousDebt;
  final double netPayout;

  PayoutSummary({
    required this.workerId,
    required this.workerName,
    required this.dailyWage,
    required this.totalDaysWorked,
    required this.totalWageEarned,
    required this.totalAdvances,
    this.previousDebt = 0.0,
    required this.netPayout,
  });
}

class FinancialSummary {
  final double totalWages;
  final double totalAdvances;
  final double totalMaterials;
  final double totalPayments;

  FinancialSummary({
    required this.totalWages,
    required this.totalAdvances,
    required this.totalMaterials,
    required this.totalPayments,
  });

  /// The "Corporate" total expenses (Accrual)
  double get totalExpenses => totalWages + totalMaterials; 
  
  /// The "Maalem" real cash out (What actually left the pocket)
  double get totalCashOut => totalAdvances + totalMaterials;
  
  double get totalIncome => totalPayments;

  /// Accrual Balance
  double get netBalance => totalIncome - totalExpenses;

  /// Real Cash in Pocket
  double get cashInPocket => totalIncome - totalCashOut;
}

/// Per-workshop history for a specific worker
class WorkshopHistoryItem {
  final String workshopId;
  final String workshopTitle;
  final double daysWorked;
  final double totalEarned;
  final double totalAdvances;
  final double netBalance;

  WorkshopHistoryItem({
    required this.workshopId,
    required this.workshopTitle,
    required this.daysWorked,
    required this.totalEarned,
    required this.totalAdvances,
    required this.netBalance,
  });
}

/// Aggregated career stats for a worker
class WorkerCareerStats {
  final double totalDaysWorked;
  final double totalWagesEarned;
  final double totalAdvancesTaken;
  final double netBalance;
  final double attendanceRate;
  final double avgDailyEarning;
  final List<WorkshopHistoryItem> workshopHistory;

  WorkerCareerStats({
    required this.totalDaysWorked,
    required this.totalWagesEarned,
    required this.totalAdvancesTaken,
    required this.netBalance,
    required this.attendanceRate,
    required this.avgDailyEarning,
    required this.workshopHistory,
  });
}
