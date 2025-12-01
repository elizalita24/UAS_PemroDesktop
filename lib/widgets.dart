// lib/widgets.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'dart:math';
import 'models.dart';
import 'helpers.dart';

// ============================================================
// KONSTANTA WARNA & STYLE
// ============================================================

class AppColors {
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFF5C842);
  static const Color background = Color(0xFF0A0A0A);
  static const Color surface = Color(0xFF1A1A1A);
  static const Color surfaceLight = Color(0xFF2A2A2A);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Colors.white70;
  static const Color holiday = Color(0xFFE53935);
  static const Color taskBlue = Color(0xFF4FC3F7);
  static const Color taskBlueDark = Color(0xFF0288D1);
}

// ============================================================
// FLOATING PARTICLES (Background Animation)
// ============================================================

class FloatingParticles extends StatefulWidget {
  const FloatingParticles({super.key});

  @override
  State<FloatingParticles> createState() => _FloatingParticlesState();
}

class _FloatingParticlesState extends State<FloatingParticles> 
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<_Particle> particles = [];
  final Random random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();

    for (int i = 0; i < 30; i++) {
      particles.add(_Particle(
        x: random.nextDouble(),
        y: random.nextDouble(),
        size: random.nextDouble() * 3 + 1,
        speed: random.nextDouble() * 0.5 + 0.2,
      ));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _ParticlesPainter(particles, _controller.value),
          size: Size.infinite,
        );
      },
    );
  }
}

class _Particle {
  double x, y;
  final double size, speed;
  _Particle({required this.x, required this.y, required this.size, required this.speed});
}

class _ParticlesPainter extends CustomPainter {
  final List<_Particle> particles;
  final double animation;

  _ParticlesPainter(this.particles, this.animation);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.gold.withOpacity(0.3)
      ..style = PaintingStyle.fill;

    for (var p in particles) {
      p.y = (p.y + p.speed * 0.001) % 1.0;
      canvas.drawCircle(Offset(p.x * size.width, p.y * size.height), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============================================================
// HOVER SCALE WIDGET
// ============================================================

class HoverScale extends StatefulWidget {
  final Widget child;
  final double scale;
  final Duration duration;
  final VoidCallback? onTap;

  const HoverScale({
    super.key,
    required this.child,
    this.scale = 1.1,
    this.duration = const Duration(milliseconds: 200),
    this.onTap,
  });

  @override
  State<HoverScale> createState() => _HoverScaleState();
}

class _HoverScaleState extends State<HoverScale> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: widget.duration,
          transform: Matrix4.identity()..scale(_isHovered ? widget.scale : 1.0),
          transformAlignment: Alignment.center,
          child: widget.child,
        ),
      ),
    );
  }
}

// ============================================================
// CALENDAR TILE (Tanggal Individual)
// ============================================================

class CalendarTile extends StatefulWidget {
  final CalendarDay calendarDay;
  final bool isCurrentMonth;
  final bool isSelected; // ADDED
  final VoidCallback onTap;

  const CalendarTile({
    super.key,
    required this.calendarDay,
    required this.isCurrentMonth,
    required this.onTap,
    this.isSelected = false, // default false
  });

  @override
  State<CalendarTile> createState() => _CalendarTileState();
}

class _CalendarTileState extends State<CalendarTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final day = widget.calendarDay;
    final isToday = day.isToday;
    final isHoliday = day.isHoliday;
    final isSunday = day.isSunday; // new
    final isSelected = widget.isSelected; // use this
    final hasEvents = day.activeTasks.isNotEmpty;

    // highlight as red if holiday OR selected OR Sunday
    final highlightRed = isHoliday || isSelected || isSunday;

    // label for display (holiday name or "Minggu" for Sundays)
    final label = day.holidayName ?? (isSunday && !isHoliday ? 'Minggu' : null);

    // Warna teks untuk kondisi berbeda
    final textColorForDate = isToday
        ? AppColors.background
        : (highlightRed ? Colors.black : AppColors.textPrimary);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.all(2),
          transform: Matrix4.identity()..scale(_isHovered ? 1.12 : 1.0),
          transformAlignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: isToday
                ? const LinearGradient(colors: [AppColors.gold, AppColors.goldLight])
                : null,
            color: isToday ? null : (highlightRed ? AppColors.holiday : AppColors.surfaceLight),
            border: Border.all(
              color: isToday
                  ? Colors.transparent
                  : (highlightRed ? Colors.transparent : (_isHovered ? AppColors.gold : AppColors.gold.withOpacity(0.2))),
              width: _isHovered ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: (isToday || (_isHovered && !highlightRed))
                ? [
                    BoxShadow(
                      color: AppColors.gold.withOpacity(_isHovered ? 0.4 : 0.3),
                      blurRadius: _isHovered ? 12 : 8,
                      spreadRadius: _isHovered ? 3 : 2,
                    ),
                  ]
                : null,
          ),
          // Untuk kotak merah (holiday atau selected) tampil solid tanpa Opacity
          child: (highlightRed)
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${day.date.day}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: _isHovered ? 18 : 16,
                        color: Colors.black,
                      ),
                    ),
                    if (label != null) ...[
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    if (hasEvents) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: day.activeTasks.take(3).map((task) {
                          return Container(
                            margin: const EdgeInsets.all(2),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: getPriorityColor(task.priority),
                              shape: BoxShape.circle,
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                )
              : Opacity(
                  opacity: widget.isCurrentMonth ? 1.0 : 0.4,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${day.date.day}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: _isHovered ? 18 : 16,
                          color: textColorForDate,
                        ),
                      ),
                      if (day.holidayName != null && _isHovered)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Text(
                            day.holidayName!,
                            style: const TextStyle(fontSize: 8, color: AppColors.holiday),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      if (hasEvents)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: day.activeTasks.take(3).map((task) {
                            return Container(
                              margin: const EdgeInsets.all(1),
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: getPriorityColor(task.priority),
                                shape: BoxShape.circle,
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

// ============================================================
// CALENDAR GRID
// ============================================================

class CalendarGrid extends StatelessWidget {
  final List<CalendarDay> calendarDays;
  final DateTime currentMonth;
  final DateTime? selectedDate; // ADDED
  final Function(DateTime) onDateTap;

  const CalendarGrid({
    super.key,
    required this.calendarDays,
    required this.currentMonth,
    required this.onDateTap,
    this.selectedDate, // optional
  });

  @override
  Widget build(BuildContext context) {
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
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Header hari
          Row(
            children: ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab']
                .asMap()
                .entries
                .map((entry) => Expanded(
                      child: Center(
                        child: Text(
                          entry.value,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: entry.key == 0 ? AppColors.holiday : AppColors.gold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
          const Divider(color: AppColors.gold, height: 24),
          // Grid tanggal
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 0.85,
            ),
            itemCount: calendarDays.length,
            itemBuilder: (context, index) {
              final calendarDay = calendarDays[index];
              final isCurrentMonth = calendarDay.date.year == currentMonth.year &&
                  calendarDay.date.month == currentMonth.month;
              final isSelected = selectedDate != null && isSameDay(calendarDay.date, selectedDate!);

              return CalendarTile(
                calendarDay: calendarDay,
                isCurrentMonth: isCurrentMonth,
                isSelected: isSelected, // pass selection
                onTap: () => onDateTap(calendarDay.date),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TASK CARD (Style Google Calendar - Biru)
// ============================================================

class TaskCard extends StatelessWidget {
  final TaskModel task;
  final VoidCallback onTap;
  final VoidCallback onComplete;
  final VoidCallback onDelete;

  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    required this.onComplete,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = task.isCompleted;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: isCompleted
              ? [Colors.grey.shade700, Colors.grey.shade800]
              : [AppColors.taskBlue, AppColors.taskBlueDark],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: (isCompleted ? Colors.grey : AppColors.taskBlue).withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // Checkbox
                GestureDetector(
                  onTap: onComplete,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isCompleted ? Colors.green.shade400 : Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: isCompleted
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                // Info Task
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${getTypeIcon(task.type)} ${task.title}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Colors.white,
                          decoration: isCompleted ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (task.startTime != null)
                        Text(
                          '${formatTimeOfDay(task.startTime!)}${task.endTime != null ? ' - ${formatTimeOfDay(task.endTime!)}' : ''}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withOpacity(0.8),
                            decoration: isCompleted ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      if (task.notes.isNotEmpty)
                        Text(
                          task.notes,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.6),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                // Priority Badge
                if (!isCompleted)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: getPriorityColor(task.priority).withOpacity(0.3),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: getPriorityColor(task.priority)),
                    ),
                    child: Text(
                      task.priority.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: getPriorityColor(task.priority),
                      ),
                    ),
                  ),
                // Delete Button (untuk task yang sudah selesai)
                if (isCompleted)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.white70),
                    onPressed: onDelete,
                    iconSize: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// TASK DAY GROUP (Kelompok tugas per hari - Style Google Calendar)
// ============================================================

class TaskDayGroup extends StatelessWidget {
  final DateTime date;
  final List<TaskModel> tasks;
  final Function(TaskModel) onTaskTap;
  final Function(String) onTaskComplete;
  final Function(String) onTaskDelete;

  const TaskDayGroup({
    super.key,
    required this.date,
    required this.tasks,
    required this.onTaskTap,
    required this.onTaskComplete,
    required this.onTaskDelete,
  });

  @override
  Widget build(BuildContext context) {
    // Sort berdasarkan prioritas
    final sortedTasks = sortByPriority(tasks);
    final isToday = isSameDay(date, DateTime.now());
    final isTomorrow = isSameDay(date, DateTime.now().add(const Duration(days: 1)));

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kolom Tanggal (Kiri)
          Container(
            width: 70,
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  getDayNameShort(date.weekday),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isToday ? AppColors.gold : AppColors.textSecondary,
                  ),
                ),
                Text(
                  '${date.day}',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: isToday ? AppColors.gold : AppColors.textPrimary,
                  ),
                ),
                if (isToday)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'HARI INI',
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: AppColors.background,
                      ),
                    ),
                  )
                else if (isTomorrow)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.taskBlue,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'BESOK',
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Kolom Tasks (Kanan)
          Expanded(
            child: Column(
              children: sortedTasks.map((task) => TaskCard(
                task: task,
                onTap: () => onTaskTap(task),
                onComplete: () => onTaskComplete(task.id),
                onDelete: () => onTaskDelete(task.id),
              )).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TASK LIST VIEW (Tampilan Daftar Tugas seperti Google Calendar)
// ============================================================

class TaskListView extends StatelessWidget {
  final List<TaskModel> tasks;
  final bool showCompletedOnly;
  final Function(TaskModel) onTaskTap;
  final Function(String) onTaskComplete;
  final Function(String) onTaskDelete;

  const TaskListView({
    super.key,
    required this.tasks,
    required this.showCompletedOnly,
    required this.onTaskTap,
    required this.onTaskComplete,
    required this.onTaskDelete,
  });

  @override
  Widget build(BuildContext context) {
    // Filter berdasarkan status
    final filteredTasks = showCompletedOnly
        ? tasks.where((t) => t.isCompleted && !t.isDeleted).toList()
        : tasks.where((t) => !t.isDeleted).toList();

    if (filteredTasks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(
                showCompletedOnly ? Icons.check_circle_outline : Icons.event_busy,
                size: 64,
                color: Colors.white.withOpacity(0.2),
              ),
              const SizedBox(height: 16),
              Text(
                showCompletedOnly
                    ? 'Tidak ada tugas yang selesai'
                    : 'Belum ada tugas',
                style: TextStyle(color: Colors.white.withOpacity(0.5)),
              ),
            ],
          ),
        ),
      );
    }

    // Kelompokkan berdasarkan tanggal
    final groupedTasks = groupTasksByDate(filteredTasks);
    final sortedDates = groupedTasks.keys.toList()
      ..sort((a, b) => a.compareTo(b));

    return Column(
      children: sortedDates.map((date) => TaskDayGroup(
        date: date,
        tasks: groupedTasks[date]!,
        onTaskTap: onTaskTap,
        onTaskComplete: onTaskComplete,
        onTaskDelete: onTaskDelete,
      )).toList(),
    );
  }
}

// ============================================================
// CONFLICT DIALOG
// ============================================================

class ConflictDialog extends StatelessWidget {
  final ConflictResult conflictResult;
  final VoidCallback onAutoReschedule;
  final VoidCallback onManualReschedule;
  final VoidCallback onForceAdd;
  final VoidCallback onCancel;

  const ConflictDialog({
    super.key,
    required this.conflictResult,
    required this.onAutoReschedule,
    required this.onManualReschedule,
    required this.onForceAdd,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.surface, AppColors.background.withOpacity(0.95)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.holiday, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.holiday.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.warning_amber, color: AppColors.holiday),
                ),
                const SizedBox(width: 12),
                const Text(
                  '⚠️ Jadwal Bentrok!',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.holiday,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            // Pesan konflik
            Text(
              conflictResult.message ?? 'Terjadi bentrok jadwal',
              style: const TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            
            // Tombol aksi
            if (conflictResult.suggestedTime != null) ...[
              _buildActionButton(
                label: '✓ Pindah Otomatis',
                subtitle: 'Pindahkan ke slot yang disarankan',
                color: Colors.green,
                onTap: onAutoReschedule,
              ),
              const SizedBox(height: 12),
            ],
            
            _buildActionButton(
              label: '📅 Atur Manual',
              subtitle: 'Pilih waktu sendiri',
              color: AppColors.taskBlue,
              onTap: onManualReschedule,
            ),
            const SizedBox(height: 12),
            
            _buildActionButton(
              label: '⚡ Tetap Tambahkan',
              subtitle: 'Abaikan konflik',
              color: AppColors.gold,
              onTap: onForceAdd,
            ),
            const SizedBox(height: 12),
            
            TextButton(
              onPressed: onCancel,
              child: const Text(
                'Batal',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.5)),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                  fontSize: 16,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: color.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// REMINDER DIALOG
// ============================================================

class ReminderDialog extends StatelessWidget {
  final ReminderInfo reminder;
  final VoidCallback onDismiss;
  final VoidCallback onViewTask;

  const ReminderDialog({
    super.key,
    required this.reminder,
    required this.onDismiss,
    required this.onViewTask,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 350),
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
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.gold, AppColors.goldLight],
                ),
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(
                Icons.notifications_active,
                size: 40,
                color: AppColors.background,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '🔔 Pengingat ${reminder.reminderLabel}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.gold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${getTypeIcon(reminder.task.type)} ${reminder.task.title}',
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            if (reminder.task.startTime != null) ...[
              const SizedBox(height: 8),
              Text(
                'Dimulai pukul ${formatTimeOfDay(reminder.task.startTime!)}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: onDismiss,
                    child: const Text('Tutup', style: TextStyle(color: AppColors.textSecondary)),
                  ),
                ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onViewTask,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.background,
                    ),
                    child: const Text('Lihat'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ADD/EDIT TASK DIALOG
// ============================================================

class TaskFormDialog extends StatefulWidget {
  final TaskModel? task;
  final DateTime? initialDate;
  final Function(TaskModel) onSave;

  const TaskFormDialog({
    super.key,
    this.task,
    this.initialDate,
    required this.onSave,
  });

  @override
  State<TaskFormDialog> createState() => _TaskFormDialogState();
}

class _TaskFormDialogState extends State<TaskFormDialog> {
  late TextEditingController _titleController;
  late TextEditingController _notesController;
  late DateTime _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  String _priority = 'medium';
  String _type = 'event';
  bool _isTitleValid = true;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _notesController = TextEditingController(text: widget.task?.notes ?? '');
    _selectedDate = widget.task?.date ?? widget.initialDate ?? DateTime.now();
    _startTime = widget.task?.startTime;
    _endTime = widget.task?.endTime;
    _priority = widget.task?.priority ?? 'medium';
    _type = widget.task?.type ?? 'event';
    _isTitleValid = widget.task != null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_titleController.text.isEmpty) {
      setState(() => _isTitleValid = false);
      HapticFeedback.heavyImpact();
      return;
    }

    final task = TaskModel(
      id: widget.task?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text,
      date: _selectedDate,
      startTime: _startTime,
      endTime: _endTime,
      priority: _priority,
      type: _type,
      notes: _notesController.text,
      isCompleted: widget.task?.isCompleted ?? false,
      isDeleted: widget.task?.isDeleted ?? false,
    );

    widget.onSave(task);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isUpdate = widget.task != null;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.surface, AppColors.background.withOpacity(0.95)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.gold, width: 2),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.gold, AppColors.goldLight],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isUpdate ? Icons.edit : Icons.add,
                      color: AppColors.background,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isUpdate ? 'Edit Event' : 'Tambah Event Baru',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Judul
              _buildTextField(
                controller: _titleController,
                label: 'Judul Event *',
                icon: Icons.title,
                isValid: _isTitleValid,
                onChanged: (v) => setState(() => _isTitleValid = v.isNotEmpty),
              ),
              if (!_isTitleValid)
                const Padding(
                  padding: EdgeInsets.only(top: 4, left: 8),
                  child: Text(
                    'Judul event wajib diisi',
                    style: TextStyle(color: AppColors.holiday, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 16),

              // Tanggal
              _buildDateTile(
                title: 'Tanggal *',
                value: DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate),
                icon: Icons.calendar_today,
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                    builder: (ctx, child) => Theme(
                      data: ThemeData.dark().copyWith(
                        colorScheme: const ColorScheme.dark(
                          primary: AppColors.gold,
                          surface: AppColors.surface,
                        ),
                      ),
                      child: child!,
                    ),
                  );
                  if (date != null) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedDate = date);
                  }
                },
              ),
              const SizedBox(height: 12),

              // Waktu Mulai & Selesai
              Row(
                children: [
                  Expanded(
                    child: _buildDateTile(
                      title: 'Waktu Mulai',
                      value: _startTime?.format(context) ?? 'Belum diatur',
                      icon: Icons.access_time,
                      onTap: () async {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: _startTime ?? TimeOfDay.now(),
                          builder: (ctx, child) => Theme(
                            data: ThemeData.dark().copyWith(
                              colorScheme: const ColorScheme.dark(
                                primary: AppColors.gold,
                                surface: AppColors.surface,
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (time != null) {
                          HapticFeedback.selectionClick();
                          setState(() => _startTime = time);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDateTile(
                      title: 'Waktu Selesai',
                      value: _endTime?.format(context) ?? 'Belum diatur',
                      icon: Icons.access_time_filled,
                      onTap: () async {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: _endTime ?? _startTime ?? TimeOfDay.now(),
                          builder: (ctx, child) => Theme(
                            data: ThemeData.dark().copyWith(
                              colorScheme: const ColorScheme.dark(
                                primary: AppColors.gold,
                                surface: AppColors.surface,
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (time != null) {
                          HapticFeedback.selectionClick();
                          setState(() => _endTime = time);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Jenis
              _buildDropdown(
                label: 'Jenis',
                value: _type,
                icon: Icons.category,
                items: ['deadline', 'meeting', 'event', 'personal']
                    .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text('${getTypeIcon(t)} ${getTypeLabel(t)}'),
                        ))
                    .toList(),
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => _type = v!);
                },
              ),
              const SizedBox(height: 16),

              // Prioritas
              _buildDropdown(
                label: 'Prioritas',
                value: _priority,
                icon: Icons.flag,
                items: ['high', 'medium', 'low']
                    .map((p) => DropdownMenuItem(
                          value: p,
                          child: Text(getPriorityLabel(p)),
                        ))
                    .toList(),
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => _priority = v!);
                },
              ),
              const SizedBox(height: 16),

              // Catatan
              _buildTextField(
                controller: _notesController,
                label: 'Catatan (Opsional)',
                icon: Icons.notes,
                maxLines: 3,
              ),
              const SizedBox(height: 24),

              // Tombol
              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      label: 'Batal',
                      isPrimary: false,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildActionButton(
                      label: isUpdate ? 'Perbarui' : 'Tambah',
                      isPrimary: true,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    bool isValid = true,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isValid ? AppColors.gold.withOpacity(0.3) : AppColors.holiday,
          width: 2,
        ),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(color: AppColors.textPrimary),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: isValid ? AppColors.textSecondary : AppColors.holiday,
          ),
          prefixIcon: Icon(icon, color: isValid ? AppColors.gold : AppColors.holiday),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildDateTile({
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.gold.withOpacity(0.3), width: 2),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.gold),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(value, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: AppColors.gold, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required IconData icon,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gold.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.gold),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<String>(
              value: value,
              decoration: InputDecoration(
                labelText: label,
                labelStyle: const TextStyle(color: AppColors.textSecondary),
                border: InputBorder.none,
              ),
              dropdownColor: AppColors.surface,
              style: const TextStyle(color: AppColors.textPrimary),
              items: items,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required bool isPrimary,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onPressed();
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: isPrimary
                ? const LinearGradient(colors: [AppColors.gold, AppColors.goldLight])
                : null,
            color: isPrimary ? null : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isPrimary ? Colors.transparent : AppColors.gold.withOpacity(0.3),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isPrimary ? AppColors.background : AppColors.textSecondary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// STATS CARD
// ============================================================

class StatsCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const StatsCard({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return HoverScale(
      scale: 1.05,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.withOpacity(0.2), color.withOpacity(0.05)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.5), width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: [color, color.withOpacity(0.7)],
              ).createShader(bounds),
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SUCCESS ANIMATION
// ============================================================

class SuccessAnimation extends StatefulWidget {
  const SuccessAnimation({super.key});

  @override
  State<SuccessAnimation> createState() => _SuccessAnimationState();
}

class _SuccessAnimationState extends State<SuccessAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _checkAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.5, curve: Curves.elasticOut)),
    );

    _checkAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.5, 1.0, curve: Curves.easeOut)),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [AppColors.gold, AppColors.goldLight]),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withOpacity(0.5),
                blurRadius: 40,
                spreadRadius: 10,
              ),
            ],
          ),
          child: AnimatedBuilder(
            animation: _checkAnimation,
            builder: (context, child) {
              return CustomPaint(
                painter: _CheckmarkPainter(_checkAnimation.value),
                size: const Size(120, 120),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CheckmarkPainter extends CustomPainter {
  final double progress;
  _CheckmarkPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.background
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    final center = Offset(size.width / 2, size.height / 2);
    path.moveTo(center.dx - 20, center.dy);
    path.lineTo(center.dx - 5, center.dy + 15);
    path.lineTo(center.dx + 20, center.dy - 15);

    final pathMetric = path.computeMetrics().first;
    final extractPath = pathMetric.extractPath(0.0, pathMetric.length * progress);
    canvas.drawPath(extractPath, paint);
  }

  @override
  bool shouldRepaint(_CheckmarkPainter oldDelegate) => oldDelegate.progress != progress;
}

// ============================================================
// MONTH YEAR PICKER DIALOG
// ============================================================

class MonthYearPickerDialog extends StatefulWidget {
  final int initialYear;
  final int initialMonth;
  final Function(int year, int month) onConfirm;

  const MonthYearPickerDialog({
    super.key,
    required this.initialYear,
    required this.initialMonth,
    required this.onConfirm,
  });

  @override
  State<MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<MonthYearPickerDialog> {
  late int _selectedYear;
  late int _selectedMonth;
  final TextEditingController _searchController = TextEditingController();
  List<int> _filteredYears = [];

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialYear;
    _selectedMonth = widget.initialMonth;
    _generateYears();
  }

  void _generateYears() {
    final currentYear = DateTime.now().year;
    _filteredYears = List.generate(21, (index) => currentYear - 10 + index);
  }

  void _filterYears(String query) {
    if (query.isEmpty) {
      _generateYears();
    } else {
      final currentYear = DateTime.now().year;
      final allYears = List.generate(100, (index) => currentYear - 50 + index);
      _filteredYears = allYears
          .where((year) => year.toString().contains(query))
          .toList();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.surface, AppColors.background.withOpacity(0.95)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.gold, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.gold, AppColors.goldLight],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(22),
                  topRight: Radius.circular(22),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_month, color: AppColors.background),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Pilih Bulan & Tahun',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.background,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.background),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search Tahun
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.gold.withOpacity(0.3)),
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(color: AppColors.textPrimary),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Cari Tahun',
                          labelStyle: TextStyle(color: AppColors.textSecondary),
                          prefixIcon: Icon(Icons.search, color: AppColors.gold),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.all(16),
                        ),
                        onChanged: _filterYears,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Pilih Bulan
                    const Text(
                      'Pilih Bulan:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: 2.5,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: 12,
                      itemBuilder: (context, index) {
                        final month = index + 1;
                        final isSelected = month == _selectedMonth;
                        
                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedMonth = month);
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              decoration: BoxDecoration(
                                gradient: isSelected
                                    ? const LinearGradient(
                                        colors: [AppColors.gold, AppColors.goldLight],
                                      )
                                    : null,
                                color: isSelected ? null : AppColors.surfaceLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.transparent
                                      : AppColors.gold.withOpacity(0.3),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  months[index],
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppColors.background
                                        : AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Pilih Tahun
                    const Text(
                      'Pilih Tahun:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 200,
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: 2.5,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: _filteredYears.length,
                        itemBuilder: (context, index) {
                          final year = _filteredYears[index];
                          final isSelected = year == _selectedYear;
                          
                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedYear = year);
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                decoration: BoxDecoration(
                                  gradient: isSelected
                                      ? const LinearGradient(
                                          colors: [AppColors.gold, AppColors.goldLight],
                                        )
                                      : null,
                                  color: isSelected ? null : AppColors.surfaceLight,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? Colors.transparent
                                        : AppColors.gold.withOpacity(0.3),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    year.toString(),
                                    style: TextStyle(
                                      color: isSelected
                                          ? AppColors.background
                                          : AppColors.textPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Footer Buttons
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.gold.withOpacity(0.3)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.gold.withOpacity(0.3),
                            ),
                          ),
                          child: const Text(
                            'Batal',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          widget.onConfirm(_selectedYear, _selectedMonth);
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.gold, AppColors.goldLight],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Konfirmasi',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.background,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}