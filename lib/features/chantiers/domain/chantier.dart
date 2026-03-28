import 'package:uuid/uuid.dart';

enum WorkshopStatus { active, finished, paused }

class Workshop {
  final String id;
  final String title;
  final String? location;
  final WorkshopStatus status;
  final DateTime createdAt;

  Workshop({
    String? id,
    required this.title,
    this.location,
    this.status = WorkshopStatus.active,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  Workshop copyWith({
    String? title,
    String? location,
    WorkshopStatus? status,
  }) {
    return Workshop(
      id: id,
      title: title ?? this.title,
      location: location ?? this.location,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'location': location,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Workshop.fromMap(Map<String, dynamic> map) {
    return Workshop(
      id: map['id'] as String,
      title: map['title'] as String,
      location: map['location'] as String?,
      status: WorkshopStatus.values.firstWhere((e) => e.name == map['status']),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  String get statusLabel {
    switch (status) {
      case WorkshopStatus.active:
        return 'نشط';
      case WorkshopStatus.finished:
        return 'مكتمل';
      case WorkshopStatus.paused:
        return 'متوقف';
    }
  }
}

class Expense {
  final String id;
  final String workshopId;
  final String itemName;
  final double quantity;
  final double price;
  final DateTime date;

  Expense({
    String? id,
    required this.workshopId,
    required this.itemName,
    this.quantity = 1,
    required this.price,
    DateTime? date,
  })  : id = id ?? const Uuid().v4(),
        date = date ?? DateTime.now();

  double get total => quantity * price;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'workshop_id': workshopId,
      'item_name': itemName,
      'quantity': quantity,
      'price': price,
      'date': date.toIso8601String(),
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as String,
      workshopId: map['workshop_id'] as String,
      itemName: map['item_name'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      price: (map['price'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
    );
  }
}

class ClientPayment {
  final String id;
  final String workshopId;
  final double amountReceived;
  final DateTime date;

  ClientPayment({
    String? id,
    required this.workshopId,
    required this.amountReceived,
    DateTime? date,
  })  : id = id ?? const Uuid().v4(),
        date = date ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'workshop_id': workshopId,
      'amount_received': amountReceived,
      'date': date.toIso8601String(),
    };
  }

  factory ClientPayment.fromMap(Map<String, dynamic> map) {
    return ClientPayment(
      id: map['id'] as String,
      workshopId: map['workshop_id'] as String,
      amountReceived: (map['amount_received'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
    );
  }
}

class WorkshopTask {
  final String id;
  final String workshopId;
  final String description;
  final DateTime dueDate;
  final bool isCompleted;

  WorkshopTask({
    String? id,
    required this.workshopId,
    required this.description,
    required this.dueDate,
    this.isCompleted = false,
  }) : id = id ?? const Uuid().v4();

  WorkshopTask copyWith({bool? isCompleted}) {
    return WorkshopTask(
      id: id,
      workshopId: workshopId,
      description: description,
      dueDate: dueDate,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  bool get isOverdue => !isCompleted && dueDate.isBefore(DateTime.now());

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'workshop_id': workshopId,
      'description': description,
      'due_date': dueDate.toIso8601String(),
      'is_completed': isCompleted ? 1 : 0,
    };
  }

  factory WorkshopTask.fromMap(Map<String, dynamic> map) {
    return WorkshopTask(
      id: map['id'] as String,
      workshopId: map['workshop_id'] as String,
      description: map['description'] as String,
      dueDate: DateTime.parse(map['due_date'] as String),
      isCompleted: (map['is_completed'] as int) == 1,
    );
  }
}
