import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../bloc/task/task_cubit.dart';
import '../../bloc/task/task_state.dart';
import '../../bloc/auth/auth_cubit.dart';
import '../../bloc/auth/auth_state.dart';
import '../../models/task_model.dart';
import '../create_task_modal.dart';

const _kGreen = Color(0xFF10B981);
const _kGreenDark = Color(0xFF059669);
const _kGreenLight = Color(0xFFD1FAE5);
const _kBg = Color(0xFFF0F4F8);
const _kText = Color(0xFF111827);
const _kSubtext = Color(0xFF6B7280);

class UpcomingTasksScreen extends StatelessWidget {
  const UpcomingTasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    if (authState is AuthSuccess) {
      final taskCubit = context.read<TaskCubit>();
      if (taskCubit.state is TaskInitial) {
        Future.microtask(() => taskCubit.loadUpcomingTasks(authState.token));
      }
    }

    return Container(
      color: _kBg,
      child: BlocListener<TaskCubit, TaskState>(
        listener: (context, state) {
          final authState = context.read<AuthCubit>().state;
          if (authState is! AuthSuccess) return;

          if (state is TaskCreated || state is TaskUpdated || state is TaskDeleted) {
            context.read<TaskCubit>().loadUpcomingTasks(authState.token);
          } else if (state is TaskError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error: ${state.message}'),
                backgroundColor: const Color(0xFFEF4444),
              ),
            );
          }
        },
        child: BlocBuilder<TaskCubit, TaskState>(
          builder: (context, state) {
            return CustomScrollView(
              slivers: [
                // ── Header ──
                SliverToBoxAdapter(
                  child: _buildHeader(context, state),
                ),
                // ── Lista de tareas ──
                if (state is TaskLoading)
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator(color: _kGreen)),
                  )
                else if (state is TaskError)
                  SliverFillRemaining(child: _buildError(state.message))
                else if (state is TaskLoadedPersonal) ...[
                  _buildTaskList(state),
                ] else
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator(color: _kGreen)),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, TaskState state) {
    int total = 0;
    if (state is TaskLoadedPersonal) {
      total = state.tasks.length;
    }

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Próximas tareas',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tareas con fecha límite',
                    style: const TextStyle(fontSize: 13, color: _kSubtext),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => showDialog(
                  context: context,
                  builder: (_) => const CreateTaskModal(),
                ),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _kGreen,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Stats row
          Row(
            children: [
              _StatCard(
                value: '$total',
                label: 'Pendientes',
                icon: Icons.access_time_rounded,
                color: const Color(0xFFF59E0B),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList(TaskLoadedPersonal state) {
    final tasks = state.tasks.map((map) => Task.fromJson(map)).toList();

    if (tasks.isEmpty) {
      return const SliverFillRemaining(child: _EmptyState());
    }

    // Agrupar por fecha
    final Map<String, List<Task>> groupedTasks = {};
    for (var task in tasks) {
      if (task.dueDate != null) {
        final dueDate = DateTime.parse(task.dueDate!);
        final key = _getDateGroupKey(dueDate);
        if (!groupedTasks.containsKey(key)) {
          groupedTasks[key] = [];
        }
        groupedTasks[key]!.add(task);
      }
    }

    if (groupedTasks.isEmpty) {
      return const SliverFillRemaining(child: _EmptyState());
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final key = groupedTasks.keys.elementAt(index);
            final tasksInGroup = groupedTasks[key]!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Group header
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, top: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: _kGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        key,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _kGreen,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: _kGreenLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${tasksInGroup.length}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _kGreenDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ...tasksInGroup.map((task) => _TaskCard(task: task)),
                const SizedBox(height: 16),
              ],
            );
          },
          childCount: groupedTasks.length,
        ),
      ),
    );
  }

  String _getDateGroupKey(DateTime date) {
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));
    final nextWeek = now.add(const Duration(days: 7));

    if (_isSameDay(date, now)) {
      return 'Hoy';
    } else if (_isSameDay(date, tomorrow)) {
      return 'Mañana';
    } else if (date.isBefore(nextWeek)) {
      return 'Esta semana';
    } else {
      return DateFormat('MMMM yyyy', 'es').format(date);
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildError(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Color(0xFFEF4444)),
          const SizedBox(height: 12),
          const Text(
            'Error al cargar tareas',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kText),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: const TextStyle(fontSize: 12, color: _kSubtext),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── STAT CARD ─────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 5),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 9, color: _kSubtext),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── EMPTY STATE ───────────────────────────────────────
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _kGreenLight,
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.event_available_rounded,
              size: 36,
              color: _kGreen,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Sin tareas próximas',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _kText),
          ),
          const SizedBox(height: 6),
          const Text(
            'Las tareas con fecha límite aparecerán aquí',
            style: TextStyle(fontSize: 13, color: _kSubtext),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── TASK CARD ─────────────────────────────────────────
class _TaskCard extends StatelessWidget {
  final Task task;
  const _TaskCard({required this.task});

  @override
  Widget build(BuildContext context) {
    final isCompleted = task.status == 'DONE';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCompleted ? const Color(0xFFD1FAE5) : const Color(0xFFF3F4F6),
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: GestureDetector(
          onTap: () => _toggleCompletion(context),
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: isCompleted ? _kGreen : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: isCompleted ? _kGreen : const Color(0xFFD1D5DB),
                width: 1.5,
              ),
            ),
            child: isCompleted
                ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                : null,
          ),
        ),
        title: Text(
          task.title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isCompleted ? _kSubtext : _kText,
            decoration: isCompleted ? TextDecoration.lineThrough : null,
            decorationColor: _kSubtext,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _PriorityBadge(priority: task.priority),
              if (task.dueDate != null) _DueDateBadge(dueDate: task.dueDate!),
              if (task.categoryDetails != null)
                _CategoryBadge(details: task.categoryDetails!),
            ],
          ),
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_horiz, size: 18, color: Color(0xFFADB5BD)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onSelected: (value) {
            if (value == 'edit') _editTask(context);
            if (value == 'delete') _deleteTask(context);
          },
          itemBuilder: (ctx) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 16),
                  SizedBox(width: 8),
                  Text('Editar', style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, size: 16, color: Color(0xFFEF4444)),
                  SizedBox(width: 8),
                  Text(
                    'Eliminar',
                    style: TextStyle(fontSize: 13, color: Color(0xFFEF4444)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleCompletion(BuildContext context) {
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthSuccess) return;
    final newStatus = task.completed ? 'TODO' : 'DONE';
    context.read<TaskCubit>().updateTask(task.id, {'estado': newStatus}, authState.token);
  }

  void _editTask(BuildContext context) => showDialog(
        context: context,
        builder: (_) => CreateTaskModal(task: task),
      );

  void _deleteTask(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Eliminar tarea?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text('¿Deseas eliminar "${task.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final authState = context.read<AuthCubit>().state;
              if (authState is AuthSuccess) {
                context.read<TaskCubit>().deleteTask(task.id, authState.token);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}

// ── BADGES ────────────────────────────────────────────
class _PriorityBadge extends StatelessWidget {
  final String priority;
  const _PriorityBadge({required this.priority});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color text;
    String label;
    switch (priority) {
      case 'A':
        bg = const Color(0xFFFEE2E2);
        text = const Color(0xFFDC2626);
        label = 'Alta';
        break;
      case 'M':
        bg = const Color(0xFFFEF3C7);
        text = const Color(0xFFD97706);
        label = 'Media';
        break;
      default:
        bg = const Color(0xFFD1FAE5);
        text = const Color(0xFF059669);
        label = 'Baja';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: text),
      ),
    );
  }
}

class _DueDateBadge extends StatelessWidget {
  final String dueDate;
  const _DueDateBadge({required this.dueDate});

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(dueDate);
    if (date == null) return const SizedBox.shrink();
    final diff = date.difference(DateTime.now()).inDays;
    Color bg;
    Color text;
    String label;
    if (diff < 0) {
      bg = const Color(0xFFFEE2E2);
      text = const Color(0xFFDC2626);
      label = 'Vencida';
    } else if (diff == 0) {
      bg = const Color(0xFFFEF3C7);
      text = const Color(0xFFD97706);
      label = 'Hoy';
    } else {
      bg = const Color(0xFFF3F4F6);
      text = const Color(0xFF6B7280);
      label = '${date.day}/${date.month}';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.calendar_today_outlined, size: 9, color: text),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: text),
          ),
        ],
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final Map<String, dynamic> details;
  const _CategoryBadge({required this.details});

  @override
  Widget build(BuildContext context) {
    Color color = Colors.grey;
    try {
      final raw = (details['color'] ?? '').toString().replaceAll('#', '');
      final hex = raw.length == 6 ? 'FF$raw' : raw;
      color = Color(int.parse(hex, radix: 16));
    } catch (_) {}
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            details['nombre'] ?? '',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}