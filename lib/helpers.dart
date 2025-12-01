// lib/helpers.dart
import 'package:flutter/material.dart';
import 'dart:async';
import 'models.dart';

// ============================================================
// DAFTAR HARI LIBUR NASIONAL INDONESIA
// ============================================================

/// Daftar hari libur nasional Indonesia 2024-2026
final Map<DateTime, String> nationalHolidays = {
  // 2024
  DateTime(2024, 1, 1): 'Tahun Baru 2024',
  DateTime(2024, 2, 8): 'Isra Mi\'raj',
  DateTime(2024, 2, 10): 'Tahun Baru Imlek',
  DateTime(2024, 3, 11): 'Hari Raya Nyepi',
  DateTime(2024, 3, 29): 'Wafat Isa Almasih',
  DateTime(2024, 3, 31): 'Paskah',
  DateTime(2024, 4, 10): 'Idul Fitri',
  DateTime(2024, 4, 11): 'Idul Fitri',
  DateTime(2024, 5, 1): 'Hari Buruh',
  DateTime(2024, 5, 9): 'Kenaikan Isa Almasih',
  DateTime(2024, 5, 23): 'Hari Raya Waisak',
  DateTime(2024, 6, 1): 'Hari Lahir Pancasila',
  DateTime(2024, 6, 17): 'Idul Adha',
  DateTime(2024, 7, 7): 'Tahun Baru Islam',
  DateTime(2024, 8, 17): 'Hari Kemerdekaan RI',
  DateTime(2024, 9, 16): 'Maulid Nabi Muhammad',
  DateTime(2024, 12, 25): 'Hari Natal',
  
  // 2025
  DateTime(2025, 1, 1): 'Tahun Baru 2025',
  DateTime(2025, 1, 27): 'Isra Mi\'raj',
  DateTime(2025, 1, 29): 'Tahun Baru Imlek',
  DateTime(2025, 3, 29): 'Hari Raya Nyepi',
  DateTime(2025, 3, 31): 'Idul Fitri',
  DateTime(2025, 4, 1): 'Idul Fitri',
  DateTime(2025, 4, 18): 'Wafat Isa Almasih',
  DateTime(2025, 4, 20): 'Paskah',
  DateTime(2025, 5, 1): 'Hari Buruh',
  DateTime(2025, 5, 12): 'Hari Raya Waisak',
  DateTime(2025, 5, 29): 'Kenaikan Isa Almasih',
  DateTime(2025, 6, 1): 'Hari Lahir Pancasila',
  DateTime(2025, 6, 6): 'Idul Adha',
  DateTime(2025, 6, 27): 'Tahun Baru Islam',
  DateTime(2025, 8, 17): 'Hari Kemerdekaan RI',
  DateTime(2025, 9, 5): 'Maulid Nabi Muhammad',
  DateTime(2025, 12, 25): 'Hari Natal',
  
  // 2026
  DateTime(2026, 1, 1): 'Tahun Baru 2026',
  DateTime(2026, 2, 17): 'Tahun Baru Imlek',
  DateTime(2026, 3, 20): 'Idul Fitri',
  DateTime(2026, 3, 21): 'Idul Fitri',
  DateTime(2026, 4, 3): 'Wafat Isa Almasih',
  DateTime(2026, 5, 1): 'Hari Buruh',
  DateTime(2026, 5, 14): 'Kenaikan Isa Almasih',
  DateTime(2026, 5, 27): 'Idul Adha',
  DateTime(2026, 6, 1): 'Hari Lahir Pancasila',
  DateTime(2026, 8, 17): 'Hari Kemerdekaan RI',
  DateTime(2026, 12, 25): 'Hari Natal',
};

/// Cek apakah tanggal adalah hari libur
bool isHoliday(DateTime date) {
  final normalized = DateTime(date.year, date.month, date.day);
  return nationalHolidays.containsKey(normalized);
}

/// Mendapatkan nama hari libur
String? getHolidayName(DateTime date) {
  final normalized = DateTime(date.year, date.month, date.day);
  return nationalHolidays[normalized];
}

// ============================================================
// SISTEM PENGINGAT (REMINDER)
// ============================================================

/// Callback type untuk reminder
typedef ReminderCallback = void Function(ReminderInfo reminder);

/// Kelas untuk mengelola reminder
class ReminderManager {
  static final ReminderManager _instance = ReminderManager._internal();
  factory ReminderManager() => _instance;
  ReminderManager._internal();

  final List<Timer> _activeTimers = [];
  final List<ReminderInfo> _scheduledReminders = [];
  ReminderCallback? onReminderTriggered;

  /// Jadwalkan pengingat H-1 jam dan H-5 menit
  void scheduleReminders(TaskModel task) {
    if (task.startTime == null || task.isCompleted || task.isDeleted) return;

    final taskDateTime = task.fullDateTime;
    final now = DateTime.now();

    // H-1 jam
    final oneHourBefore = taskDateTime.subtract(const Duration(hours: 1));
    if (oneHourBefore.isAfter(now)) {
      _scheduleReminder(task, oneHourBefore, const Duration(hours: 1));
    }

    // H-5 menit
    final fiveMinutesBefore = taskDateTime.subtract(const Duration(minutes: 5));
    if (fiveMinutesBefore.isAfter(now)) {
      _scheduleReminder(task, fiveMinutesBefore, const Duration(minutes: 5));
    }
  }

  void _scheduleReminder(TaskModel task, DateTime reminderTime, Duration beforeStart) {
    final now = DateTime.now();
    final delay = reminderTime.difference(now);

    if (delay.isNegative) return;

    final reminder = ReminderInfo(
      task: task,
      beforeStart: beforeStart,
      reminderTime: reminderTime,
    );

    _scheduledReminders.add(reminder);

    final timer = Timer(delay, () {
      if (onReminderTriggered != null && !task.isCompleted && !task.isDeleted) {
        onReminderTriggered!(reminder);
      }
    });

    _activeTimers.add(timer);
  }

  /// Batalkan semua reminder untuk task tertentu
  void cancelRemindersForTask(String taskId) {
    _scheduledReminders.removeWhere((r) => r.task.id == taskId);
  }

  /// Batalkan semua reminder
  void cancelAllReminders() {
    for (var timer in _activeTimers) {
      timer.cancel();
    }
    _activeTimers.clear();
    _scheduledReminders.clear();
  }

  /// Mendapatkan reminder yang akan datang
  List<ReminderInfo> getUpcomingReminders() {
    return _scheduledReminders.where((r) => !r.isTriggered).toList();
  }
}

// ============================================================
// DETEKSI DAN PENANGANAN KONFLIK JADWAL
// ============================================================

/// Cek apakah dua task bentrok
bool isConflict(TaskModel a, TaskModel b) {
  // Jika salah satu tidak punya waktu, tidak bisa bentrok
  if (a.startTime == null || b.startTime == null) return false;
  
  // Jika beda tanggal, tidak bentrok
  if (a.date.year != b.date.year || 
      a.date.month != b.date.month || 
      a.date.day != b.date.day) return false;

  final aStart = a.startTime!.hour * 60 + a.startTime!.minute;
  final aEnd = a.endTime != null 
      ? a.endTime!.hour * 60 + a.endTime!.minute 
      : aStart + 60;
  
  final bStart = b.startTime!.hour * 60 + b.startTime!.minute;
  final bEnd = b.endTime != null 
      ? b.endTime!.hour * 60 + b.endTime!.minute 
      : bStart + 60;

  // Cek overlap
  return (aStart < bEnd && aEnd > bStart);
}

/// Deteksi konflik dari daftar task
List<TaskModel> detectConflicts(List<TaskModel> allTasks, TaskModel newTask) {
  return allTasks.where((task) {
    if (task.id == newTask.id) return false;
    if (task.isCompleted || task.isDeleted) return false;
    return isConflict(task, newTask);
  }).toList();
}

/// Cari slot waktu terdekat yang kosong
DateTime? findNearestSlot(List<TaskModel> allTasks, TaskModel task, {int searchDays = 7}) {
  if (task.startTime == null) return null;

  final duration = task.durationMinutes;
  final baseDate = task.date;

  // Cari di hari yang sama dulu
  final sameDaySlot = _findSlotInDay(allTasks, baseDate, duration, task.startTime!);
  if (sameDaySlot != null) return sameDaySlot;

  // Cari di hari-hari berikutnya
  for (int i = 1; i <= searchDays; i++) {
    final searchDate = baseDate.add(Duration(days: i));
    final slot = _findSlotInDay(allTasks, searchDate, duration, task.startTime!);
    if (slot != null) return slot;
  }

  return null;
}

DateTime? _findSlotInDay(List<TaskModel> allTasks, DateTime date, int durationMinutes, TimeOfDay preferredTime) {
  // Filter task di hari tersebut
  final dayTasks = allTasks.where((t) {
    return t.date.year == date.year && 
           t.date.month == date.month && 
           t.date.day == date.day &&
           t.startTime != null &&
           !t.isCompleted && 
           !t.isDeleted;
  }).toList();

  // Sort berdasarkan waktu mulai
  dayTasks.sort((a, b) {
    final aMin = a.startTime!.hour * 60 + a.startTime!.minute;
    final bMin = b.startTime!.hour * 60 + b.startTime!.minute;
    return aMin.compareTo(bMin);
  });

  // Daftar slot yang sudah terisi
  final occupiedSlots = dayTasks.map((t) {
    final start = t.startTime!.hour * 60 + t.startTime!.minute;
    final end = t.endTime != null 
        ? t.endTime!.hour * 60 + t.endTime!.minute 
        : start + 60;
    return {'start': start, 'end': end};
  }).toList();

  // Cari slot kosong (jam kerja 07:00 - 22:00)
  final workStart = 7 * 60; // 07:00
  final workEnd = 22 * 60;  // 22:00
  
  // Coba waktu yang sama dengan preferensi dulu
  final preferredMinutes = preferredTime.hour * 60 + preferredTime.minute;
  if (_isSlotAvailable(preferredMinutes, durationMinutes, occupiedSlots, workStart, workEnd)) {
    return DateTime(date.year, date.month, date.day, preferredTime.hour, preferredTime.minute);
  }

  // Cari slot terdekat dengan waktu preferensi
  for (int offset = 30; offset <= 12 * 60; offset += 30) {
    // Coba setelah waktu preferensi
    final afterSlot = preferredMinutes + offset;
    if (_isSlotAvailable(afterSlot, durationMinutes, occupiedSlots, workStart, workEnd)) {
      return DateTime(date.year, date.month, date.day, afterSlot ~/ 60, afterSlot % 60);
    }

    // Coba sebelum waktu preferensi
    final beforeSlot = preferredMinutes - offset;
    if (_isSlotAvailable(beforeSlot, durationMinutes, occupiedSlots, workStart, workEnd)) {
      return DateTime(date.year, date.month, date.day, beforeSlot ~/ 60, beforeSlot % 60);
    }
  }

  return null;
}

bool _isSlotAvailable(int startMinutes, int duration, List<Map<String, int>> occupied, int workStart, int workEnd) {
  if (startMinutes < workStart || startMinutes + duration > workEnd) return false;

  for (var slot in occupied) {
    if (startMinutes < slot['end']! && startMinutes + duration > slot['start']!) {
      return false;
    }
  }
  return true;
}

/// Hasil pengecekan konflik dengan saran
ConflictResult checkConflictWithSuggestion(List<TaskModel> allTasks, TaskModel newTask) {
  final conflicts = detectConflicts(allTasks, newTask);
  
  if (conflicts.isEmpty) {
    return ConflictResult(hasConflict: false);
  }

  final suggestedSlot = findNearestSlot(allTasks, newTask);
  
  String message = 'Jadwal bentrok dengan: ${conflicts.map((c) => c.title).join(", ")}';
  if (suggestedSlot != null) {
    message += '\n\nSlot kosong terdekat: ${_formatDateTime(suggestedSlot)}';
  }

  return ConflictResult(
    hasConflict: true,
    conflictingTasks: conflicts,
    suggestedTime: suggestedSlot,
    message: message,
  );
}

String _formatDateTime(DateTime dt) {
  final days = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
  final months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${days[dt.weekday % 7]}, ${dt.day} ${months[dt.month]} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

// ============================================================
// SORTING DAN PRIORITAS
// ============================================================

/// Urutan prioritas (semakin kecil semakin tinggi)
int getPriorityOrder(String priority) {
  switch (priority) {
    case 'high': return 0;
    case 'medium': return 1;
    case 'low': return 2;
    default: return 3;
  }
}

/// Sort tasks berdasarkan prioritas dan waktu
List<TaskModel> sortByPriority(List<TaskModel> tasks) {
  final sorted = List<TaskModel>.from(tasks);
  sorted.sort((a, b) {
    // Prioritas completed task lebih rendah
    if (a.isCompleted && !b.isCompleted) return 1;
    if (!a.isCompleted && b.isCompleted) return -1;

    // Sort berdasarkan prioritas
    final priorityCompare = getPriorityOrder(a.priority).compareTo(getPriorityOrder(b.priority));
    if (priorityCompare != 0) return priorityCompare;

    // Sort berdasarkan waktu
    if (a.startTime != null && b.startTime != null) {
      final aMinutes = a.startTime!.hour * 60 + a.startTime!.minute;
      final bMinutes = b.startTime!.hour * 60 + b.startTime!.minute;
      return aMinutes.compareTo(bMinutes);
    }

    return 0;
  });
  return sorted;
}

/// Kelompokkan tasks berdasarkan tanggal
Map<DateTime, List<TaskModel>> groupTasksByDate(List<TaskModel> tasks) {
  final grouped = <DateTime, List<TaskModel>>{};
  
  for (var task in tasks) {
    final dateKey = DateTime(task.date.year, task.date.month, task.date.day);
    grouped.putIfAbsent(dateKey, () => []);
    grouped[dateKey]!.add(task);
  }

  // Sort setiap grup berdasarkan prioritas
  for (var key in grouped.keys) {
    grouped[key] = sortByPriority(grouped[key]!);
  }

  return grouped;
}

// ============================================================
// UTILITY FUNCTIONS
// ============================================================

/// Format TimeOfDay ke string
String formatTimeOfDay(TimeOfDay time) {
  return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

/// Parse string ke TimeOfDay
TimeOfDay? parseTimeOfDay(String? timeStr) {
  if (timeStr == null || timeStr.isEmpty) return null;
  final parts = timeStr.split(':');
  if (parts.length != 2) return null;
  return TimeOfDay(
    hour: int.tryParse(parts[0]) ?? 0,
    minute: int.tryParse(parts[1]) ?? 0,
  );
}

/// Mendapatkan label prioritas dengan emoji
String getPriorityLabel(String priority) {
  switch (priority) {
    case 'high': return '🔴 Penting & Mendesak';
    case 'medium': return '🟡 Penting Tidak Mendesak';
    case 'low': return '🟢 Opsional';
    default: return '';
  }
}

/// Mendapatkan warna prioritas
Color getPriorityColor(String priority) {
  switch (priority) {
    case 'high': return Colors.red.shade400;
    case 'medium': return const Color(0xFFD4AF37);
    case 'low': return Colors.green.shade400;
    default: return Colors.grey;
  }
}

/// Mendapatkan icon tipe
String getTypeIcon(String type) {
  switch (type) {
    case 'deadline': return '⏰';
    case 'meeting': return '🤝';
    case 'event': return '📌';
    case 'personal': return '🌟';
    default: return '📌';
  }
}

/// Mendapatkan label tipe
String getTypeLabel(String type) {
  switch (type) {
    case 'deadline': return 'Deadline';
    case 'meeting': return 'Rapat';
    case 'event': return 'Event';
    case 'personal': return 'Pribadi';
    default: return 'Event';
  }
}

/// Mendapatkan warna tipe
Color getTypeColor(String type) {
  switch (type) {
    case 'deadline': return Colors.red.shade300;
    case 'meeting': return Colors.blue.shade300;
    case 'event': return Colors.orange.shade300;
    case 'personal': return Colors.purple.shade300;
    default: return Colors.grey.shade300;
  }
}

/// Cek apakah tanggal sama
bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Mendapatkan nama hari dalam bahasa Indonesia
String getDayName(int weekday) {
  const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
  return days[(weekday - 1) % 7];
}

/// Mendapatkan nama hari singkat
String getDayNameShort(int weekday) {
  const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  return days[(weekday - 1) % 7];
}

/// Mendapatkan nama bulan dalam bahasa Indonesia
String getMonthName(int month) {
  const months = ['', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
                  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
  return months[month];
}