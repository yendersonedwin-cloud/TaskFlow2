import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../bloc/task/task_cubit.dart';
import '../../bloc/task/task_state.dart';
import '../../bloc/auth/auth_cubit.dart';
import '../../bloc/auth/auth_state.dart';
import '../../models/task_model.dart';

const _kGreen = Color(0xFF10B981);
const _kGreenDark = Color(0xFF059669);
const _kGreenLight = Color(0xFFD1FAE5);
const _kBg = Color(0xFFF0F4F8);
const _kText = Color(0xFF111827);
const _kSubtext = Color(0xFF6B7280);

class CompletedScreen extends StatelessWidget {
  const CompletedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    if (authState is AuthSuccess) {
      final taskCubit = context.read<TaskCubit>();
      if (taskCubit.state is TaskInitial) {
        Future.microtask(() => taskCubit.loadCompletedTasks(authState.token));
      }
    }

    return Container(
      color: _kBg,
      child: BlocListener<TaskCubit, TaskState>(
        listener: (context, state) {
          final authState = context.read<AuthCubit>().state;
          if (authState is! AuthSuccess) return;
          if (state is TaskCreated || state is TaskUpdated || state is TaskDeleted) {
            context.read<TaskCubit>().loadCompletedTasks(authState.token);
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
    int completed = 0;
    if (state is TaskLoadedPersonal) {
      final tasks = state.tasks.map((map) => Task.fromJson(map)).toList();
      total = tasks.length;
      completed = tasks.where((t) => t.status == 'DONE').length;
    }

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tareas completadas',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '¡Buen trabajo! 🎉',
                    style: TextStyle(fontSize: 13, color: _kSubtext),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Stats row
          Row(
            children: [
              _StatCard(
                value: '$completed',
                label: 'Completadas',
                icon: Icons.check_circle_outline_rounded,
                color: _kGreen,
              ),
              const SizedBox(width: 8),
              _StatCard(
                value: '$total',
                label: 'Total',
                icon: Icons.assignment_outlined,
                color: const Color(0xFF3B82F6),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList(TaskLoadedPersonal state) {
    final allTasks = state.tasks.map((map) => Task.fromJson(map)).toList();
    final completedTasks = allTasks.where((task) => task.status == 'DONE').toList();

    if (completedTasks.isEmpty) {
      return const SliverFillRemaining(child: _EmptyState());
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _CompletedTaskCard(task: completedTasks[index]),
          childCount: completedTasks.length,
        ),
      ),
    );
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
              Icons.inbox_outlined,
              size: 36,
              color: _kGreen,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Sin tareas completadas',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _kText),
          ),
          const SizedBox(height: 6),
          const Text(
            'Las tareas completadas aparecerán aquí',
            style: TextStyle(fontSize: 13, color: _kSubtext),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── COMPLETED TASK CARD ───────────────────────────────
class _CompletedTaskCard extends StatelessWidget {
  final Task task;
  const _CompletedTaskCard({required this.task});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCFCE7), width: 1),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: _kGreen,
            borderRadius: BorderRadius.circular(7),
          ),
          child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
        ),
        title: Text(
          task.title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: _kText,
            decoration: TextDecoration.lineThrough,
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
              if (task.dueDate != null)
                Text(
                  'Completada el ${DateFormat('d/M/yyyy', 'es').format(DateTime.parse(task.dueDate!))}',
                  style: const TextStyle(fontSize: 11, color: _kSubtext),
                ),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Restore button
            GestureDetector(
              onTap: () => _restoreTask(context),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFDBEAFE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.restore_rounded, size: 16, color: Color(0xFF3B82F6)),
              ),
            ),
            const SizedBox(width: 8),
            // Delete button
            GestureDetector(
              onTap: () => _deleteTask(context),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.delete_outline, size: 16, color: Color(0xFFEF4444)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _restoreTask(BuildContext context) {
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthSuccess) return;
    context.read<TaskCubit>().updateTask(
          task.id,
          {'estado': 'TODO'},
          authState.token,
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${task.title}" restaurada a tareas pendientes'),
        backgroundColor: _kGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _deleteTask(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          '¿Eliminar permanentemente?',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text(
          '¿Estás seguro de eliminar "${task.title}"? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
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
              Navigator.pop(dialogContext);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}

// ── PRIORITY BADGE ────────────────────────────────────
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