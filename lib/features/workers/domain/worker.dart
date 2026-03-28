import 'package:uuid/uuid.dart';

enum WorkerRank { maalem, khaddam }

class Worker {
  final String id;
  final String name;
  final String? phone;
  final WorkerRank rank;
  final double defaultWage;
  final bool isActive;

  Worker({
    String? id,
    required this.name,
    this.phone,
    required this.rank,
    double? defaultWage,
    this.isActive = true,
  })  : id = id ?? const Uuid().v4(),
        defaultWage = defaultWage ?? (rank == WorkerRank.maalem ? 150.0 : 100.0);

  Worker copyWith({
    String? name,
    String? phone,
    WorkerRank? rank,
    double? defaultWage,
    bool? isActive,
  }) {
    return Worker(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      rank: rank ?? this.rank,
      defaultWage: defaultWage ?? this.defaultWage,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'rank': rank.name,
      'default_wage': defaultWage,
      'is_active': isActive ? 1 : 0,
    };
  }

  factory Worker.fromMap(Map<String, dynamic> map) {
    return Worker(
      id: map['id'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      rank: WorkerRank.values.firstWhere((e) => e.name == map['rank']),
      defaultWage: (map['default_wage'] as num).toDouble(),
      isActive: (map['is_active'] as int) == 1,
    );
  }

  String get rankLabel {
    switch (rank) {
      case WorkerRank.maalem:
        return 'معلم';
      case WorkerRank.khaddam:
        return 'خدّام';
    }
  }
}
