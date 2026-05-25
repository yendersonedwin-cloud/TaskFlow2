import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/task/task_cubit.dart';
import '../../bloc/task/task_state.dart';
import '../../bloc/auth/auth_cubit.dart';
import '../../bloc/auth/auth_state.dart';
import '../../bloc/category/category_cubit.dart';
import '../../bloc/category/category_state.dart';
import '../../models/task_model.dart';
import '../create_task_modal.dart';

const _kGreen = Color(0xFF10B981);
const _kGreenDark = Color(0xFF059669);
const _kGreenLight = Color(0xFFD1FAE5);
const _kBg = Color(0xFFF0F4F8);
const _kText = Color(0xFF111827);
const _kSubtext = Color(0xFF6B7280);

class CategoryScreen extends StatefulWidget {
  final int categoryId;
  const CategoryScreen({super.key, required this.categoryId});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authState = context.read<AuthCubit>().state;
      if (authState is AuthSuccess) {
        context.read<TaskCubit>().loadPersonalTasks(authState.token);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _kBg,
      child: BlocListener<TaskCubit, TaskState>(
        listener: (context, state) {
          final authState = context.read<AuthCubit>().state;
          if (authState is! AuthSuccess) return;
          if (state is TaskCreated || state is TaskUpdated || state is TaskDeleted) {
            context.read<TaskCubit>().loadPersonalTasks(authState.token);
          }
        },
        child: BlocBuilder<CategoryCubit, CategoryState>(
          builder: (context, catState) {
            String categoryName = 'Categoría';
            Color categoryColor = _kGreen;
            
            if (catState is CategoryLoaded) {
              final category = catState.categories.firstWhere(
                (cat) => cat.id == widget.categoryId,
                orElse: () => catState.categories.first,
              );
              categoryName = category.name;
              categoryColor = category.getColor();
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ──
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: categoryColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(Icons.label_rounded, color: categoryColor, size: 24),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  categoryName,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: _kText,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Tareas de esta categoría',
                                  style: TextStyle(fontSize: 13, color: _kSubtext),
                                ),
                              ],
                            ),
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
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Lista de tareas ──
                Expanded(
                  child: BlocBuilder<TaskCubit, TaskState>(
                    builder: (context, state) {
                      if (state is TaskInitial || state is TaskLoading) {
                        return const Center(child: CircularProgressIndicator(color: _kGreen));
                      }
                      if (state is TaskError) {
                        return _buildError(state.message);
                      }
                      if (state is TaskLoadedPersonal) {
                        final categoryTasks = state.tasks
                            .where((task) => task['categoria'] == widget.categoryId)
                            .toList();

                        if (categoryTasks.isEmpty) {
                          return _buildEmpty(categoryName);
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                          itemCount: categoryTasks.length,
                          itemBuilder: (context, index) => _TaskCard(
                            task: Task.fromJson(categoryTasks[index]),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmpty(String categoryName) {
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
            child: const Icon(Icons.label_outline_rounded, size: 36, color: _kGreen),
          ),
          const SizedBox(height: 16),
          Text(
            'Sin tareas en $categoryName',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _kText),
          ),
          const SizedBox(height: 6),
          const Text(
            'Crea una tarea y asígnala a esta categoría',
            style: TextStyle(fontSize: 13, color: _kSubtext),
            textAlign: TextAlign.center,
          ),
        ],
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
                  Text('Eliminar', style: TextStyle(fontSize: 13, color: Color(0xFFEF4444))),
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