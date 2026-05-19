import 'package:flutter/material.dart';

class ActivityLog {
  final String id;
  final String message;
  final DateTime timestamp;
  final IconData icon;
  final Color color;

  ActivityLog({
    required this.id,
    required this.message,
    required this.timestamp,
    required this.icon,
    required this.color,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'message': message,
        'timestamp': timestamp.toIso8601String(),
        'icon': icon.codePoint,
        'color': color.toARGB32(),
      };

  factory ActivityLog.fromJson(Map<String, dynamic> json) => ActivityLog(
        id: json['id'],
        message: json['message'],
        timestamp: DateTime.parse(json['timestamp']),
        icon: IconData(json['icon'], fontFamily: 'MaterialIcons'),
        color: Color(json['color']),
      );
}
