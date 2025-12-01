// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'models.dart';
import 'helpers.dart';
import 'controllers.dart';
import 'widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  runApp(const SmartCalendarApp());
}

class SmartCalendarApp extends StatelessWidget {
  const SmartCalendarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kalender Cerdas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.amber,
        scaffoldBackgroundColor: AppColors.background,
        useMaterial3: true,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.gold,
          secondary: AppColors.goldLight,
          surface: AppColors.surface,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

// ============================================================
// SPLASH SCREEN
// ============================================================

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _controller.forward();

    Future.delayed(const Duration(milliseconds: 3000), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                const CalendarHomePage(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 800),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const FloatingParticles(),
          Center(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [AppColors.gold, AppColors.goldLight],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withOpacity(0.5),
                            blurRadius: 30,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.calendar_month,
                        size: 80,
                        color: AppColors.background,
                      ),
                    ),
                    const SizedBox(height: 30),
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [AppColors.gold, AppColors.goldLight],
                      ).createShader(bounds),
                      child: const Text(
                        'KALENDER CERDAS',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Royal Edition',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.gold,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CALENDAR HOME PAGE (Main Screen)
// ============================================================

class CalendarHomePage extends StatefulWidget {
  const CalendarHomePage({super.key});

  @override
  State<CalendarHomePage> createState() => _CalendarHomePageState();
}

class _CalendarHomePageState extends State<CalendarHomePage>
    with TickerProviderStateMixin {
  final TaskController _taskController = TaskController();
  final CalendarController _calendarController = CalendarController();
  
  bool _showStats = false;
  bool _showCompletedOnly = false;
  late AnimationController _fabController;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    
    _loadData();
    _setupReminders();
  }

  Future<void> _loadData() async {
    await _taskController.loadTasks();
    _updateCalendar();
  }

  void _setupReminders() {
    _taskController.setReminderCallback((reminder) {
      _showReminderDialog(reminder);
    });
  }

  void _updateCalendar() {
    _calendarController.updateTasksInCalendar(_taskController.visibleTasks);
    setState(() {});
  }

  @override
  void dispose() {
    _fabController.dispose();
    _taskController.dispose();
    super.dispose();
  }

  void _showReminderDialog(ReminderInfo reminder) {
    showDialog(
      context: context,
      builder: (context) => ReminderDialog(
        reminder: reminder,
        onDismiss: () => Navigator.pop(context),
        onViewTask: () {
          Navigator.pop(context);
          _showTaskFormDialog(task: reminder.task);
        },
      ),
    );
  }

  Future<void> _handleAddOrUpdateTask(TaskModel task, {bool isUpdate = false}) async {
    ConflictResult result;
    
    if (isUpdate) {
      result = await _taskController.updateTask(task);
    } else {
      result = await _taskController.addTask(task);
    }

    if (result.hasConflict) {
      _showConflictDialog(task, result, isUpdate: isUpdate);
    } else {
      _updateCalendar();
      _showSuccessAnimation();
    }
  }

  void _showConflictDialog(TaskModel task, ConflictResult result, {bool isUpdate = false}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ConflictDialog(
        conflictResult: result,
        onAutoReschedule: () async {
          Navigator.pop(context);
          if (result.suggestedTime != null) {
            final newTask = task.copyWith(
              date: DateTime(
                result.suggestedTime!.year,
                result.suggestedTime!.month,
                result.suggestedTime!.day,
              ),
              startTime: TimeOfDay(
                hour: result.suggestedTime!.hour,
                minute: result.suggestedTime!.minute,
              ),
            );
            
            if (isUpdate) {
              await _taskController.forceUpdateTask(newTask);
            } else {
              await _taskController.forceAddTask(newTask);
            }
            _updateCalendar();
            _showSuccessAnimation();
          }
        },
        onManualReschedule: () {
          Navigator.pop(context);
          _showTaskFormDialog(task: task);
        },
        onForceAdd: () async {
          Navigator.pop(context);
          if (isUpdate) {
            await _taskController.forceUpdateTask(task);
          } else {
            await _taskController.forceAddTask(task);
          }
          _updateCalendar();
          _showSuccessAnimation();
        },
        onCancel: () => Navigator.pop(context),
      ),
    );
  }

  void _showTaskFormDialog({TaskModel? task, DateTime? selectedDate}) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, animation, secondaryAnimation) => Container(),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          child: FadeTransition(
            opacity: animation,
            child: TaskFormDialog(
              task: task,
              initialDate: selectedDate,
              onSave: (newTask) {
                _handleAddOrUpdateTask(newTask, isUpdate: task != null);
              },
            ),
          ),
        );
      },
    );
  }

  void _showSuccessAnimation() {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const SuccessAnimation(),
    );
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _handleDeleteTask(String id) async {
    HapticFeedback.mediumImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _buildConfirmDialog(
        title: 'Hapus Tugas',
        content: 'Tugas akan dihapus dari daftar, tetapi tetap tercatat di statistik bulan ini.',
        confirmText: 'Hapus',
        isDelete: true,
      ),
    );

    if (confirmed == true) {
      await _taskController.deleteTask(id);
      _updateCalendar();
      HapticFeedback.lightImpact();
    }
  }

  void _showMonthYearPicker() {
  showDialog(
    context: context,
    builder: (context) => MonthYearPickerDialog(
      initialYear: _calendarController.currentMonth.year,
      initialMonth: _calendarController.currentMonth.month,
      onConfirm: (year, month) {
        HapticFeedback.selectionClick();
        _calendarController.goToMonth(year, month);
        _updateCalendar();
      },
    ),
  );
  }

  Widget _buildConfirmDialog({
    required String title,
    required String content,
    required String confirmText,
    bool isDelete = false,
  }) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.surface, AppColors.background.withOpacity(0.95)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.gold, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.gold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              content,
              style: const TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.surfaceLight,
                    foregroundColor: AppColors.textSecondary,
                  ),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDelete ? Colors.red.shade900 : AppColors.gold,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(confirmText),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const FloatingParticles(),
          Column(
            children: [
              _buildAppBar(),
              if (_taskController.getTomorrowTasks().isNotEmpty) _buildSmartReminder(),
              _buildNavigation(),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.1, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: SingleChildScrollView(
                    key: ValueKey('$_showStats-$_showCompletedOnly'),
                    padding: const EdgeInsets.all(16),
                    child: _showStats ? _buildStats() : _buildCalendarSection(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          HapticFeedback.mediumImpact();
          _showTaskFormDialog();
        },
        backgroundColor: AppColors.gold,
        child: const Icon(Icons.add, color: AppColors.background, size: 30),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 10,
        left: 16,
        right: 16,
        bottom: 10,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, AppColors.background.withOpacity(0.8)],
        ),
        border: const Border(bottom: BorderSide(color: AppColors.gold, width: 2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppColors.gold, AppColors.goldLight]),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.calendar_month, color: AppColors.background),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              '👑 KALENDER CERDAS',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.gold,
                letterSpacing: 1,
              ),
            ),
          ),
          _buildAppBarButton(
            icon: _showStats ? Icons.calendar_view_month : Icons.bar_chart,
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _showStats = !_showStats);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAppBarButton({required IconData icon, required VoidCallback onPressed}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.gold.withOpacity(0.3)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.gold),
        ),
      ),
    );
  }

  Widget _buildSmartReminder() {
    final tomorrowTasks = _taskController.getTomorrowTasks();
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.amber.shade900.withOpacity(0.3),
            Colors.orange.shade900.withOpacity(0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withOpacity(0.5), width: 2),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.notifications_active, color: AppColors.background),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '⚠️ Pengingat Besok:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.gold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                ...tomorrowTasks.take(3).map((task) => Text(
                  '• ${task.startTime != null ? "${formatTimeOfDay(task.startTime!)} - " : ""}${getTypeIcon(task.type)} ${task.title}',
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                )),
                if (tomorrowTasks.length > 3)
                  Text(
                    '... dan ${tomorrowTasks.length - 3} lainnya',
                    style: TextStyle(fontSize: 12, color: AppColors.gold.withOpacity(0.7)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigation() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildNavButton(
            label: 'Bulan Lalu',
            icon: Icons.arrow_back,
            onPressed: () {
              HapticFeedback.selectionClick();
              _calendarController.previousMonth();
              _updateCalendar();
            },
          ),
          _buildNavButton(
            label: 'Hari Ini',
            icon: Icons.today,
            isPrimary: true,
            onPressed: () {
              HapticFeedback.selectionClick();
              _calendarController.goToToday();
              _updateCalendar();
            },
          ),
          _buildNavButton(
            label: 'Bulan Depan',
            icon: Icons.arrow_forward,
            iconRight: true,
            onPressed: () {
              HapticFeedback.selectionClick();
              _calendarController.nextMonth();
              _updateCalendar();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNavButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    bool isPrimary = false,
    bool iconRight = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: isPrimary
                ? const LinearGradient(colors: [AppColors.gold, AppColors.goldLight])
                : null,
            color: isPrimary ? null : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isPrimary ? Colors.transparent : AppColors.gold.withOpacity(0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!iconRight) Icon(icon, size: 18, color: isPrimary ? AppColors.background : AppColors.gold),
              if (!iconRight) const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isPrimary ? AppColors.background : AppColors.gold,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              if (iconRight) const SizedBox(width: 6),
              if (iconRight) Icon(icon, size: 18, color: AppColors.gold),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarSection() {
    final currentMonth = _calendarController.currentMonth;
    
    return Column(
      children: [
        // Judul Bulan - CLICKABLE
GestureDetector(
  onTap: () {
    HapticFeedback.selectionClick();
    _showMonthYearPicker();
  },
  child: MouseRegion(
    cursor: SystemMouseCursors.click,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.gold.withOpacity(0.2),
            AppColors.goldLight.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withOpacity(0.5), width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [AppColors.gold, AppColors.goldLight],
            ).createShader(bounds),
            child: Text(
              DateFormat('MMMM yyyy', 'id_ID').format(currentMonth),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Icon(
            Icons.arrow_drop_down,
            color: AppColors.gold,
            size: 32,
          ),
        ],
      ),
    ),
  ),
),
        const SizedBox(height: 16),
        
        // Calendar Grid
        CalendarGrid(
          calendarDays: _calendarController.calendarDays,
          currentMonth: currentMonth,
          selectedDate: _calendarController.selectedDate, // ADDED
          onDateTap: (date) {
            // pilih tanggal di controller dan refresh view, lalu tampilkan form
            _calendarController.selectDate(date);
            _updateCalendar();
            _showTaskFormDialog(selectedDate: date);
          },
        ),
        const SizedBox(height: 24),
        
        // Task List Section
        _buildTaskListSection(),
      ],
    );
  }

  Widget _buildTaskListSection() {
    final currentMonth = _calendarController.currentMonth;
    final monthTasks = _taskController.getTasksByMonth(
      currentMonth.year,
      currentMonth.month,
    ).where((t) => !t.isDeleted).toList();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface, AppColors.background.withOpacity(0.9)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withOpacity(0.3), width: 2),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppColors.gold, AppColors.goldLight]),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.event_note, color: AppColors.background, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Daftar Event Bulan Ini',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Filter Tabs
          _buildFilterTabs(),
          const SizedBox(height: 20),
          
          // Task List
          TaskListView(
            tasks: monthTasks,
            showCompletedOnly: _showCompletedOnly,
            onTaskTap: (task) => _showTaskFormDialog(task: task),
            onTaskComplete: (id) async {
              await _taskController.toggleComplete(id);
              _updateCalendar();
            },
            onTaskDelete: _handleDeleteTask,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gold.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildFilterTab(
              label: 'Semua Tugas',
              isActive: !_showCompletedOnly,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _showCompletedOnly = false);
              },
            ),
          ),
          Expanded(
            child: _buildFilterTab(
              label: 'Selesai',
              isActive: _showCompletedOnly,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _showCompletedOnly = true);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTab({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            gradient: isActive
                ? const LinearGradient(colors: [AppColors.gold, AppColors.goldLight])
                : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isActive ? AppColors.background : AppColors.textSecondary,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStats() {
    final currentMonth = _calendarController.currentMonth;
    final stats = _taskController.getMonthlyStats(
      currentMonth.year,
      currentMonth.month,
    );

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface, AppColors.background.withOpacity(0.9)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withOpacity(0.3), width: 2),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppColors.gold, AppColors.goldLight]),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.bar_chart, color: AppColors.background),
              ),
              const SizedBox(width: 12),
              const Text(
                'Statistik Bulan Ini',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Stats Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 2,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              StatsCard(label: 'Total Event', value: '${stats.totalTasks}', color: AppColors.gold),
              StatsCard(label: 'Selesai', value: '${stats.completedTasks}', color: Colors.green.shade400),
              StatsCard(label: 'Pending', value: '${stats.pendingTasks}', color: AppColors.taskBlue),
              StatsCard(label: 'Dihapus', value: '${stats.deletedTasks}', color: Colors.grey.shade400),
            ],
          ),
          const SizedBox(height: 24),
          
          // Completion Rate
          if (stats.totalTasks > 0) ...[
            Text(
              'Progress: ${stats.completionRate.toStringAsFixed(1)}%',
              style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: stats.completionRate / 100,
                backgroundColor: AppColors.surfaceLight,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green.shade400),
                minHeight: 12,
              ),
            ),
          ],
          
          const SizedBox(height: 24),
          Divider(color: AppColors.gold.withOpacity(0.3)),
          const SizedBox(height: 16),
          
          // Priority breakdown
          const Text(
            'Prioritas:',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.gold, fontSize: 16),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildPriorityChip('Tinggi: ${stats.byPriority['high'] ?? 0}', Colors.red.shade400),
              _buildPriorityChip('Sedang: ${stats.byPriority['medium'] ?? 0}', AppColors.gold),
              _buildPriorityChip('Rendah: ${stats.byPriority['low'] ?? 0}', Colors.green.shade400),
            ],
          ),
          
          const SizedBox(height: 24),
          Divider(color: AppColors.gold.withOpacity(0.3)),
          const SizedBox(height: 16),
          
          // Type breakdown
          const Text(
            'Berdasarkan Jenis:',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.gold, fontSize: 16),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildTypeChip('Deadline: ${stats.byType['deadline'] ?? 0}', Colors.red.shade300),
              _buildTypeChip('Rapat: ${stats.byType['meeting'] ?? 0}', Colors.blue.shade300),
              _buildTypeChip('Event: ${stats.byType['event'] ?? 0}', Colors.orange.shade300),
              _buildTypeChip('Pribadi: ${stats.byType['personal'] ?? 0}', Colors.purple.shade300),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPriorityChip(String label, Color color) {
    return HoverScale(
      scale: 1.05,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withOpacity(0.3), color.withOpacity(0.1)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w500, fontSize: 12),
      ),
    );
  }
}