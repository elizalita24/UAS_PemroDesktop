// lib/models.dart
import 'package:flutter/material.dart';

/// Model untuk Task/Event
class TaskModel {
  String id;
  String title;
  DateTime date;
  TimeOfDay? startTime;
  TimeOfDay? endTime;
  String priority; // 'high', 'medium', 'low'
  String type; // 'deadline', 'meeting', 'event', 'personal'
  String notes;
  bool isCompleted;
  bool isDeleted; // Untuk soft delete - tetap ada di statistik

  TaskModel({
    required this.id,
    required this.title,
    required this.date,
    this.startTime,
    this.endTime,
    this.priority = 'medium',
    this.type = 'event',
    this.notes = '',
    this.isCompleted = false,
    this.isDeleted = false,
  });

  /// Konversi ke JSON untuk penyimpanan
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'date': date.toIso8601String(),
    'startTime': startTime != null ? '${startTime!.hour}:${startTime!.minute}' : null,
    'endTime': endTime != null ? '${endTime!.hour}:${endTime!.minute}' : null,
    'priority': priority,
    'type': type,
    'notes': notes,
    'isCompleted': isCompleted,
    'isDeleted': isDeleted,
  };

  /// Buat TaskModel dari JSON
  factory TaskModel.fromJson(Map<String, dynamic> json) {
    TimeOfDay? parseTime(String? timeStr) {
      if (timeStr == null) return null;
      final parts = timeStr.split(':');
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }

    return TaskModel(
      id: json['id'],
      title: json['title'],
      date: DateTime.parse(json['date']),
      startTime: parseTime(json['startTime']),
      endTime: parseTime(json['endTime']),
      priority: json['priority'] ?? 'medium',
      type: json['type'] ?? 'event',
      notes: json['notes'] ?? '',
      isCompleted: json['isCompleted'] ?? false,
      isDeleted: json['isDeleted'] ?? false,
    );
  }

  /// Copy dengan perubahan
  TaskModel copyWith({
    String? id,
    String? title,
    DateTime? date,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
    String? priority,
    String? type,
    String? notes,
    bool? isCompleted,
    bool? isDeleted,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      priority: priority ?? this.priority,
      type: type ?? this.type,
      notes: notes ?? this.notes,
      isCompleted: isCompleted ?? this.isCompleted,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  /// Mendapatkan DateTime lengkap dengan waktu
  DateTime get fullDateTime {
    if (startTime == null) return date;
    return DateTime(date.year, date.month, date.day, startTime!.hour, startTime!.minute);
  }

  /// Mendapatkan DateTime akhir
  DateTime get endDateTime {
    if (endTime == null) return fullDateTime.add(const Duration(hours: 1));
    return DateTime(date.year, date.month, date.day, endTime!.hour, endTime!.minute);
  }

  /// Cek apakah task sudah lewat
  bool get isPast => fullDateTime.isBefore(DateTime.now());

  /// Mendapatkan durasi dalam menit
  int get durationMinutes {
    if (startTime == null || endTime == null) return 60;
    return (endTime!.hour * 60 + endTime!.minute) - (startTime!.hour * 60 + startTime!.minute);
  }
}

/// Model untuk hari di kalender
class CalendarDay {
  final DateTime date;
  final bool isHoliday;
  final String? holidayName;
  List<TaskModel> tasks;

  CalendarDay({
    required this.date,
    this.isHoliday = false,
    this.holidayName,
    List<TaskModel>? tasks,
  }) : tasks = tasks ?? [];

  /// Cek apakah hari ini
  bool get isToday {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  /// Cek apakah hari Minggu
  bool get isSunday => date.weekday == DateTime.sunday;

  /// Cek apakah weekend
  bool get isWeekend => date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

  /// Mendapatkan tugas yang belum selesai dan tidak dihapus
  List<TaskModel> get activeTasks => 
      tasks.where((t) => !t.isCompleted && !t.isDeleted).toList();

  /// Mendapatkan tugas yang sudah selesai
  List<TaskModel> get completedTasks => 
      tasks.where((t) => t.isCompleted && !t.isDeleted).toList();
}

/// Model untuk hasil pengecekan konflik
class ConflictResult {
  final bool hasConflict;
  final List<TaskModel> conflictingTasks;
  final DateTime? suggestedTime;
  final String? message;

  ConflictResult({
    required this.hasConflict,
    this.conflictingTasks = const [],
    this.suggestedTime,
    this.message,
  });
}

/// Model untuk pengingat
class ReminderInfo {
  final TaskModel task;
  final Duration beforeStart;
  final DateTime reminderTime;
  final bool isTriggered;

  ReminderInfo({
    required this.task,
    required this.beforeStart,
    required this.reminderTime,
    this.isTriggered = false,
  });

  String get reminderLabel {
    if (beforeStart.inHours >= 1) {
      return 'H-${beforeStart.inHours} jam';
    } else {
      return 'H-${beforeStart.inMinutes} menit';
    }
  }
}

/// Model untuk statistik bulanan
class MonthlyStats {
  final int totalTasks;
  final int completedTasks;
  final int pendingTasks;
  final int deletedTasks;
  final Map<String, int> byType;
  final Map<String, int> byPriority;

  MonthlyStats({
    required this.totalTasks,
    required this.completedTasks,
    required this.pendingTasks,
    required this.deletedTasks,
    required this.byType,
    required this.byPriority,
  });

  double get completionRate => 
      totalTasks > 0 ? (completedTasks / totalTasks) * 100 : 0;
}