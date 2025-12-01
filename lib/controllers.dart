// lib/controllers.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'helpers.dart';

// ============================================================
// TASK CONTROLLER
// ============================================================

class TaskController extends ChangeNotifier {
  List<TaskModel> _tasks = [];
  final ReminderManager _reminderManager = ReminderManager();

  List<TaskModel> get tasks => _tasks;
  
  /// Tasks yang belum dihapus (untuk tampilan)
  List<TaskModel> get visibleTasks => 
      _tasks.where((t) => !t.isDeleted).toList();

  /// Tasks aktif (belum selesai dan belum dihapus)
  List<TaskModel> get activeTasks => 
      _tasks.where((t) => !t.isCompleted && !t.isDeleted).toList();

  /// Tasks yang sudah selesai (untuk statistik, termasuk yang sudah dihapus)
  List<TaskModel> get completedTasks => 
      _tasks.where((t) => t.isCompleted).toList();

  /// Setup reminder callback
  void setReminderCallback(ReminderCallback callback) {
    _reminderManager.onReminderTriggered = callback;
  }

  /// Load tasks dari SharedPreferences
  Future<void> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final tasksJson = prefs.getString('calendar_tasks');
    if (tasksJson != null) {
      final List<dynamic> decoded = jsonDecode(tasksJson);
      _tasks = decoded.map((e) => TaskModel.fromJson(e)).toList();
      
      // Schedule reminders untuk semua task aktif
      for (var task in activeTasks) {
        _reminderManager.scheduleReminders(task);
      }
      
      notifyListeners();
    }
  }

  /// Simpan tasks ke SharedPreferences
  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final tasksJson = jsonEncode(_tasks.map((e) => e.toJson()).toList());
    await prefs.setString('calendar_tasks', tasksJson);
  }

  /// Tambah task baru dengan pengecekan konflik
  Future<ConflictResult> addTask(TaskModel task) async {
    // Cek konflik
    final conflictResult = checkConflictWithSuggestion(_tasks, task);
    
    if (!conflictResult.hasConflict) {
      _tasks.add(task);
      _reminderManager.scheduleReminders(task);
      await _saveTasks();
      notifyListeners();
    }
    
    return conflictResult;
  }

  /// Tambah task paksa (setelah user konfirmasi konflik)
  Future<void> forceAddTask(TaskModel task) async {
    _tasks.add(task);
    _reminderManager.scheduleReminders(task);
    await _saveTasks();
    notifyListeners();
  }

  /// Update task
  Future<ConflictResult> updateTask(TaskModel task) async {
    // Cek konflik dengan task lain (exclude task yang sedang diupdate)
    final otherTasks = _tasks.where((t) => t.id != task.id).toList();
    final conflictResult = checkConflictWithSuggestion(otherTasks, task);
    
    if (!conflictResult.hasConflict) {
      final index = _tasks.indexWhere((t) => t.id == task.id);
      if (index != -1) {
        _reminderManager.cancelRemindersForTask(task.id);
        _tasks[index] = task;
        if (!task.isCompleted && !task.isDeleted) {
          _reminderManager.scheduleReminders(task);
        }
        await _saveTasks();
        notifyListeners();
      }
    }
    
    return conflictResult;
  }

  /// Update task paksa (setelah user konfirmasi konflik)
  Future<void> forceUpdateTask(TaskModel task) async {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      _reminderManager.cancelRemindersForTask(task.id);
      _tasks[index] = task;
      if (!task.isCompleted && !task.isDeleted) {
        _reminderManager.scheduleReminders(task);
      }
      await _saveTasks();
      notifyListeners();
    }
  }

  /// Soft delete task (tetap ada di statistik)
  Future<void> deleteTask(String id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index != -1) {
      _reminderManager.cancelRemindersForTask(id);
      _tasks[index] = _tasks[index].copyWith(isDeleted: true);
      await _saveTasks();
      notifyListeners();
    }
  }

  /// Hard delete task (hapus permanen)
  Future<void> permanentDeleteTask(String id) async {
    _reminderManager.cancelRemindersForTask(id);
    _tasks.removeWhere((t) => t.id == id);
    await _saveTasks();
    notifyListeners();
  }

  /// Toggle status completed
  Future<void> toggleComplete(String id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index != -1) {
      final task = _tasks[index];
      _tasks[index] = task.copyWith(isCompleted: !task.isCompleted);
      
      if (_tasks[index].isCompleted) {
        _reminderManager.cancelRemindersForTask(id);
      } else {
        _reminderManager.scheduleReminders(_tasks[index]);
      }
      
      await _saveTasks();
      notifyListeners();
    }
  }

  /// Dapatkan tasks untuk tanggal tertentu
  List<TaskModel> getTasksByDate(DateTime date) {
    return visibleTasks.where((task) => isSameDay(task.date, date)).toList();
  }

  /// Dapatkan tasks besok
  List<TaskModel> getTomorrowTasks() {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return getTasksByDate(tomorrow).where((t) => !t.isCompleted).toList();
  }

  /// Dapatkan tasks untuk bulan tertentu
  List<TaskModel> getTasksByMonth(int year, int month) {
    return _tasks.where((task) {
      return task.date.year == year && task.date.month == month;
    }).toList();
  }

  /// Dapatkan statistik bulanan
  MonthlyStats getMonthlyStats(int year, int month) {
    final monthTasks = getTasksByMonth(year, month);
    
    final completedCount = monthTasks.where((t) => t.isCompleted).length;
    final deletedCount = monthTasks.where((t) => t.isDeleted).length;
    final pendingCount = monthTasks.where((t) => !t.isCompleted && !t.isDeleted).length;
    
    final byType = <String, int>{};
    final byPriority = <String, int>{};
    
    for (var task in monthTasks) {
      byType[task.type] = (byType[task.type] ?? 0) + 1;
      byPriority[task.priority] = (byPriority[task.priority] ?? 0) + 1;
    }
    
    return MonthlyStats(
      totalTasks: monthTasks.length,
      completedTasks: completedCount,
      pendingTasks: pendingCount,
      deletedTasks: deletedCount,
      byType: byType,
      byPriority: byPriority,
    );
  }

  /// Reschedule task ke waktu yang disarankan
  Future<void> rescheduleTask(String taskId, DateTime newDateTime) async {
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index != -1) {
      final task = _tasks[index];
      final duration = task.durationMinutes;
      
      final newStartTime = TimeOfDay(hour: newDateTime.hour, minute: newDateTime.minute);
      final endMinutes = newDateTime.hour * 60 + newDateTime.minute + duration;
      final newEndTime = TimeOfDay(hour: endMinutes ~/ 60, minute: endMinutes % 60);
      
      _tasks[index] = task.copyWith(
        date: DateTime(newDateTime.year, newDateTime.month, newDateTime.day),
        startTime: newStartTime,
        endTime: newEndTime,
      );
      
      _reminderManager.cancelRemindersForTask(taskId);
      _reminderManager.scheduleReminders(_tasks[index]);
      
      await _saveTasks();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _reminderManager.cancelAllReminders();
    super.dispose();
  }
}

// ============================================================
// CALENDAR CONTROLLER
// ============================================================

class CalendarController extends ChangeNotifier {
  DateTime _currentMonth;
  DateTime? _selectedDate;
  List<CalendarDay> _calendarDays = [];

  CalendarController() : _currentMonth = DateTime.now() {
    _generateMonth();
  }

  DateTime get currentMonth => _currentMonth;
  DateTime? get selectedDate => _selectedDate;
  List<CalendarDay> get calendarDays => _calendarDays;

  /// Generate hari-hari dalam bulan
  void _generateMonth() {
    _calendarDays = [];
    
    final firstDay = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final lastDay = DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
    
    // Tambah hari kosong di awal (sesuai hari pertama bulan)
    final startingWeekday = firstDay.weekday % 7; // 0 = Minggu
    
    for (int i = 0; i < startingWeekday; i++) {
      final prevDate = firstDay.subtract(Duration(days: startingWeekday - i));
      _calendarDays.add(CalendarDay(
        date: prevDate,
        isHoliday: isHoliday(prevDate),
        holidayName: getHolidayName(prevDate),
      ));
    }
    
    // Tambah hari-hari dalam bulan
    for (int day = 1; day <= lastDay.day; day++) {
      final date = DateTime(_currentMonth.year, _currentMonth.month, day);
      _calendarDays.add(CalendarDay(
        date: date,
        isHoliday: isHoliday(date),
        holidayName: getHolidayName(date),
      ));
    }
    
    // Tambah hari di akhir untuk melengkapi minggu
    final remainingDays = 7 - (_calendarDays.length % 7);
    if (remainingDays < 7) {
      for (int i = 1; i <= remainingDays; i++) {
        final nextDate = lastDay.add(Duration(days: i));
        _calendarDays.add(CalendarDay(
          date: nextDate,
          isHoliday: isHoliday(nextDate),
          holidayName: getHolidayName(nextDate),
        ));
      }
    }
    
    notifyListeners();
  }

  /// Update tasks di calendar days
  void updateTasksInCalendar(List<TaskModel> tasks) {
    for (var calendarDay in _calendarDays) {
      calendarDay.tasks = tasks.where((task) {
        return isSameDay(task.date, calendarDay.date) && !task.isDeleted;
      }).toList();
    }
    notifyListeners();
  }

  /// Pindah ke bulan sebelumnya
  void previousMonth() {
    _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    _generateMonth();
  }

  /// Pindah ke bulan berikutnya
  void nextMonth() {
    _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    _generateMonth();
  }

  /// Pindah ke hari ini
  void goToToday() {
    _currentMonth = DateTime.now();
    _selectedDate = DateTime.now();
    _generateMonth();
  }

  /// Pindah ke bulan dan tahun tertentu (FITUR BARU)
  void goToMonth(int year, int month) {
    _currentMonth = DateTime(year, month);
    _selectedDate = null;
    _generateMonth();
  }

  /// Pilih tanggal
  void selectDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
  }

  /// Mendapatkan CalendarDay untuk tanggal tertentu
  CalendarDay? getCalendarDay(DateTime date) {
    try {
      return _calendarDays.firstWhere((d) => isSameDay(d.date, date));
    } catch (_) {
      return null;
    }
  }

  /// Cek apakah tanggal dalam bulan yang ditampilkan
  bool isInCurrentMonth(DateTime date) {
    return date.year == _currentMonth.year && date.month == _currentMonth.month;
  }
}