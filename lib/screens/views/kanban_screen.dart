import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/auth/auth_cubit.dart';
import '../../bloc/auth/auth_state.dart';
import '../../bloc/task/task_cubit.dart';
import '../../bloc/task/task_state.dart';
import '../../bloc/workspace/workspace_cubit.dart';
import '../../models/task_model.dart';
import '../create_task_modal.dart';

const _kGreen = Color(0xFF10B981);
const _kGreenDark = Color(0xFF059669);
const _kGreenLight = Color(0xFFD1FAE5);
const _kBg = Color(0xFFF0F4F8);
const _kText = Color(0xFF111827);
const _kSubtext = Color(0xFF6B7280);

class KanbanScreen extends StatefulWidget {
  final int workspaceId;
  final bool isAdmin;
  const KanbanScreen({super.key, required this.workspaceId, required this.isAdmin});

  @override
  State<KanbanScreen> createState() => _KanbanScreenState();
}

class _KanbanScreenState extends State<KanbanScreen> {
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadUserIdAndTasks();
  }

  Future<void> _loadUserIdAndTasks() async {
    final authState = context.read<AuthCubit>().state;
    if (authState is AuthSuccess) {
      _currentUserId = authState.userId;
      context.read<TaskCubit>().loadWorkspaceTasks(widget.workspaceId, authState.token);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthSuccess) {
      return const Center(child: Text('No autenticado', style: TextStyle(color: _kSubtext)));
    }

    return Container(
      color: _kBg,
      child: BlocBuilder<TaskCubit, TaskState>(
        builder: (context, state) {
          if (state is TaskLoading) {
            return const Center(child: CircularProgressIndicator(color: _kGreen));
          }
          if (state is TaskError) {
            return Center(
              child: Text('Error: ${state.message}', style: const TextStyle(color: _kSubtext)),
            );
          }
          if (state is TaskLoadedWorkspace) {
            final tasks = state.tasks.map((t) => Task.fromJson(t)).toList();
            if (tasks.isEmpty) {
              return _buildEmptyState();
            }
            return _buildKanbanBoard(tasks);
          }
          return const Center(
            child: Text('Cargando tareas...', style: TextStyle(color: _kSubtext)),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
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
            child: const Icon(Icons.task_outlined, size: 36, color: _kGreen),
          ),
          const SizedBox(height: 16),
          const Text(
            'Sin tareas en este equipo',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _kText),
          ),
          const SizedBox(height: 6),
          const Text(
            'Crea la primera tarea del equipo',
            style: TextStyle(fontSize: 13, color: _kSubtext),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildKanbanBoard(List<Task> tasks) {
    final todoTasks = tasks.where((t) => t.status == 'TODO').toList();
    final progTasks = tasks.where((t) => t.status == 'IN_PROGRESS').toList();
    final doneTasks = tasks.where((t) => t.status == 'DONE').toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        
        if (isWide) {
          // PC/Desktop: 3 columnas horizontales
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildColumn('Por hacer', todoTasks, const Color(0xFF6B7280))),
              const SizedBox(width: 12),
              Expanded(child: _buildColumn('En progreso', progTasks, const Color(0xFF3B82F6))),
              const SizedBox(width: 12),
              Expanded(child: _buildColumn('Completadas', doneTasks, _kGreen)),
            ],
          );
        } else {
          // Móvil: Lista vertical de columnas
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildColumn('Por hacer', todoTasks, const Color(0xFF6B7280)),
              const SizedBox(height: 16),
              _buildColumn('En progreso', progTasks, const Color(0xFF3B82F6)),
              const SizedBox(height: 16),
              _buildColumn('Completadas', doneTasks, _kGreen),
            ],
          );
        }
      },
    );
  }

  Widget _buildColumn(String title, List<Task> tasks, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header de columna
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${tasks.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          // Lista de tareas
          if (tasks.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.inbox_outlined, size: 32, color: Colors.grey.shade300),
                    const SizedBox(height: 8),
                    Text(
                      'Sin tareas',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: tasks.length,
              itemBuilder: (context, index) => _TaskCard(
                task: tasks[index],
                columnColor: color,
              ),
            ),
        ],
      ),
    );
  }
}

// ── TASK CARD ─────────────────────────────────────────
class _TaskCard extends StatelessWidget {
  final Task task;
  final Color columnColor;
  const _TaskCard({required this.task, required this.columnColor});

  @override
  Widget build(BuildContext context) {
    final isCompleted = task.status == 'DONE';
    final authState = context.read<AuthCubit>().state;
    final isAdmin = (authState is AuthSuccess) ? true : false; // Simplificado, usa el widget.isAdmin real
    final canEdit = isAdmin || true; // Simplificado para demo

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCompleted ? _kGreenLight : const Color(0xFFF3F4F6),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  task.title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kText,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (task.assignedTo != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: _kGreenLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'User ${task.assignedTo}',
                    style: const TextStyle(fontSize: 9, color: _kGreenDark, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          if (task.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              task.description,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _PriorityBadge(priority: task.priority),
              if (task.categoryDetails != null) _CategoryBadge(details: task.categoryDetails!),
            ],
          ),
          const SizedBox(height: 8),
          // Botones de mover
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  if (task.status != 'TODO')
                    _buildMoveButton(
                      Icons.arrow_back_rounded,
                      'Mover atrás',
                      _getPreviousState(task.status),
                      task.id,
                      context,
                    ),
                  if (task.status != 'DONE')
                    _buildMoveButton(
                      Icons.arrow_forward_rounded,
                      'Mover adelante',
                      _getNextState(task.status),
                      task.id,
                      context,
                    ),
                ],
              ),
              GestureDetector(
                onTap: () => _deleteTask(context),
                child: const Icon(
                  Icons.delete_outline,
                  size: 16,
                  color: Color(0xFFEF4444),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMoveButton(
    IconData icon,
    String tooltip,
    String newState,
    int taskId,
    BuildContext context,
  ) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: () => _moveTask(taskId, newState, context),
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 14, color: _kSubtext),
        ),
      ),
    );
  }

  String _getPreviousState(String current) {
    if (current == 'IN_PROGRESS') return 'TODO';
    if (current == 'DONE') return 'IN_PROGRESS';
    return current;
  }

  String _getNextState(String current) {
    if (current == 'TODO') return 'IN_PROGRESS';
    if (current == 'IN_PROGRESS') return 'DONE';
    return current;
  }

  void _moveTask(int taskId, String newState, BuildContext context) {
    final authState = context.read<AuthCubit>().state;
    if (authState is AuthSuccess) {
      context.read<TaskCubit>().updateTask(taskId, {'estado': newState}, authState.token);
    }
  }

  void _deleteTask(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Eliminar tarea?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text('¿Deseas eliminar "${task.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: text.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 9, color: text, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// ── CATEGORY BADGE ────────────────────────────────────
class _CategoryBadge extends StatelessWidget {
  final Map<String, dynamic> details;
  const _CategoryBadge({required this.details});

  @override
  Widget build(BuildContext context) {
    Color color = Colors.grey;
    String name = details['nombre'] ?? '';
    try {
      final raw = (details['color'] ?? '').toString().replaceAll('#', '');
      final hex = raw.length == 6 ? 'FF$raw' : raw;
      color = Color(int.parse('0x$hex'));
    } catch (_) {}
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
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
            name,
            style: TextStyle(fontSize: 9, color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}