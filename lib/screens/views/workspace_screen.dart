import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/auth/auth_cubit.dart';
import '../../bloc/auth/auth_state.dart';
import '../../bloc/task/task_cubit.dart';
import '../../bloc/task/task_state.dart';
import '../../bloc/workspace/workspace_cubit.dart';
import '../../bloc/workspace/workspace_state.dart';
import '../../models/task_model.dart';
import '../create_task_modal.dart';

const _kGreen = Color(0xFF10B981);
const _kGreenDark = Color(0xFF059669);
const _kGreenLight = Color(0xFFD1FAE5);
const _kBg = Color(0xFFF0F4F8);
const _kText = Color(0xFF111827);
const _kSubtext = Color(0xFF6B7280);

class WorkspaceScreen extends StatefulWidget {
  final int? workspaceId;
  const WorkspaceScreen({super.key, this.workspaceId});

  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic>? _workspaceData;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadData() {
    if (widget.workspaceId == null) return;
    final authState = context.read<AuthCubit>().state;
    if (authState is AuthSuccess) {
      context.read<TaskCubit>().loadWorkspaceTasks(widget.workspaceId!, authState.token);
      // Obtener datos del workspace desde el estado
      final wsState = context.read<WorkspaceCubit>().state;
      if (wsState is WorkspaceLoaded) {
        for (final w in wsState.workspaces) {
          if (w is Map && w['id'] == widget.workspaceId) {
            setState(() => _workspaceData = Map<String, dynamic>.from(w));
            break;
          }
        }
      }
    }
  }

  String get _workspaceName => _workspaceData?['nombre']?.toString() ?? 'Equipo';
  String get _workspaceEmoji => _workspaceData?['emoji']?.toString() ?? '🚀';
  String? get _workspaceCode => _workspaceData?['codigo']?.toString();
  List get _members {
    final m = _workspaceData?['miembros'];
    if (m is List) return m;
    return [];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.workspaceId == null) {
      return const Center(child: Text('Selecciona un equipo', style: TextStyle(color: _kSubtext)));
    }

    return BlocListener<TaskCubit, TaskState>(
      listener: (context, state) {
        final authState = context.read<AuthCubit>().state;
        if (authState is! AuthSuccess) return;
        if (state is TaskCreated || state is TaskUpdated || state is TaskDeleted) {
          context.read<TaskCubit>().loadWorkspaceTasks(widget.workspaceId!, authState.token);
        }
      },
      child: Container(
        color: _kBg,
        child: BlocBuilder<TaskCubit, TaskState>(
          builder: (context, taskState) {
            final tasks = _getTasks(taskState);
            return CustomScrollView(
              slivers: [
                _buildHeader(tasks),
                _buildTabs(),
                _buildTabContent(taskState, tasks),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Task> _getTasks(TaskState state) {
    if (state is TaskLoadedWorkspace) {
      return state.tasks.map((m) => Task.fromJson(m)).toList();
    }
    return [];
  }

  // ── HEADER ────────────────────────────────────────────
  Widget _buildHeader(List<Task> tasks) {
    final total = tasks.length;
    final done = tasks.where((t) => t.status == 'DONE').length;
    final pending = total - done;
    final progress = total == 0 ? 0.0 : done / total;

    return SliverToBoxAdapter(
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nombre y código
            Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(color: _kGreenLight, borderRadius: BorderRadius.circular(14)),
                  child: Center(child: Text(_workspaceEmoji, style: const TextStyle(fontSize: 24))),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_workspaceName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _kText, letterSpacing: -0.3)),
                      if (_workspaceCode != null)
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: _workspaceCode!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Código copiado'), backgroundColor: _kGreen, duration: Duration(seconds: 2)),
                            );
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: _kGreenLight, borderRadius: BorderRadius.circular(6)),
                                child: Text(_workspaceCode!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _kGreenDark, letterSpacing: 1.5)),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.copy_rounded, size: 12, color: _kSubtext),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => showDialog(context: context, builder: (_) => const CreateTaskModal()),
                  icon: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(color: _kGreen, borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                  ),
                  tooltip: 'Agregar tarea',
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Métricas
            Row(
              children: [
                _MetricCard(value: '$total', label: 'Tareas', icon: Icons.assignment_outlined, color: const Color(0xFF3B82F6)),
                const SizedBox(width: 10),
                _MetricCard(value: '$done', label: 'Completadas', icon: Icons.check_circle_outline_rounded, color: _kGreen),
                const SizedBox(width: 10),
                _MetricCard(value: '$pending', label: 'Pendientes', icon: Icons.access_time_rounded, color: const Color(0xFFF59E0B)),
                const SizedBox(width: 10),
                _MetricCard(value: '${(progress * 100).round()}%', label: 'Progreso', icon: Icons.trending_up_rounded, color: const Color(0xFF8B5CF6)),
              ],
            ),
            const SizedBox(height: 16),

            // Barra de progreso
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Progreso del equipo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kSubtext)),
                    Text('${(progress * 100).round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _kGreen)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: _kBg,
                    valueColor: const AlwaysStoppedAnimation<Color>(_kGreen),
                    minHeight: 8,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Miembros
            if (_members.isNotEmpty) _buildMembersRow(),
          ],
        ),
      ),
    );
  }

  Widget _buildMembersRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Miembros del equipo', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _kSubtext)),
            TextButton(
              onPressed: () => _showMembersSheet(),
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              child: const Text('Ver todos', style: TextStyle(fontSize: 12, color: _kGreen, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ..._members.take(5).map((m) => _buildMemberAvatar(m)),
              if (_members.length > 5)
                Container(
                  width: 36, height: 36,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(color: _kGreenLight, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                  child: Center(child: Text('+${_members.length - 5}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _kGreenDark))),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildMemberAvatar(dynamic member) {
    final m = member is Map ? member : {};
    final username = m['username']?.toString() ?? m['user']?.toString() ?? '?';
    final initial = username.isNotEmpty ? username[0].toUpperCase() : '?';
    final imageUrl = m['imagen']?.toString();

    return Container(
      width: 36, height: 36,
      margin: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(
        color: _kGreenLight,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        image: (imageUrl != null && imageUrl.isNotEmpty)
            ? DecorationImage(image: NetworkImage(imageUrl.startsWith('http') ? imageUrl : 'http://127.0.0.1:8000$imageUrl'), fit: BoxFit.cover)
            : null,
      ),
      child: (imageUrl == null || imageUrl.isEmpty)
          ? Center(child: Text(initial, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _kGreenDark)))
          : null,
    );
  }

  void _showMembersSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            Text('Miembros (${_members.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kText)),
            const SizedBox(height: 12),
            ..._members.map((m) {
              final member = m is Map ? m : {};
              final username = member['username']?.toString() ?? member['user']?.toString() ?? 'Usuario';
              final rol = member['rol']?.toString() ?? 'Miembro';
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(color: _kGreenLight, shape: BoxShape.circle),
                  child: Center(child: Text(username.isNotEmpty ? username[0].toUpperCase() : '?', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _kGreenDark))),
                ),
                title: Text(username, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kText)),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: rol.toLowerCase() == 'admin' ? _kGreenLight : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(rol, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: rol.toLowerCase() == 'admin' ? _kGreenDark : _kSubtext)),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ── TABS ──────────────────────────────────────────────
  Widget _buildTabs() {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _SliverTabBarDelegate(
        TabBar(
          controller: _tabController,
          labelColor: _kGreen,
          unselectedLabelColor: _kSubtext,
          indicatorColor: _kGreen,
          indicatorWeight: 2,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
          tabs: const [
            Tab(text: 'Kanban'),
            Tab(text: 'Métricas'),
            Tab(text: 'Config'),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent(TaskState taskState, List<Task> tasks) {
    return SliverFillRemaining(
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildKanban(taskState, tasks),
          _buildMetricsTab(tasks),
          _buildConfigTab(),
        ],
      ),
    );
  }

  // ── KANBAN ────────────────────────────────────────────
  Widget _buildKanban(TaskState state, List<Task> tasks) {
    if (state is TaskLoading) {
      return const Center(child: CircularProgressIndicator(color: _kGreen));
    }
    if (state is TaskError) {
      return Center(child: Text(state.message, style: const TextStyle(color: _kSubtext)));
    }

    final todo = tasks.where((t) => t.status == 'TODO').toList();
    final inProgress = tasks.where((t) => t.status == 'IN_PROGRESS').toList();
    final done = tasks.where((t) => t.status == 'DONE').toList();

    if (tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(color: _kGreenLight, borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.task_outlined, size: 32, color: _kGreen),
            ),
            const SizedBox(height: 16),
            const Text('Sin tareas aún', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kText)),
            const SizedBox(height: 6),
            const Text('Pulsa + para crear la primera tarea del equipo', style: TextStyle(fontSize: 13, color: _kSubtext)),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        if (todo.isNotEmpty) ...[
          _KanbanColumnHeader(title: 'Por hacer', count: todo.length, color: const Color(0xFF6B7280)),
          ...todo.map((t) => _WorkspaceTaskCard(task: t)),
          const SizedBox(height: 8),
        ],
        if (inProgress.isNotEmpty) ...[
          _KanbanColumnHeader(title: 'En progreso', count: inProgress.length, color: const Color(0xFF3B82F6)),
          ...inProgress.map((t) => _WorkspaceTaskCard(task: t)),
          const SizedBox(height: 8),
        ],
        if (done.isNotEmpty) ...[
          _KanbanColumnHeader(title: 'Completadas', count: done.length, color: _kGreen),
          ...done.map((t) => _WorkspaceTaskCard(task: t)),
        ],
      ],
    );
  }

  // ── METRICS ───────────────────────────────────────────
  Widget _buildMetricsTab(List<Task> tasks) {
    final total = tasks.length;
    final done = tasks.where((t) => t.status == 'DONE').length;
    final pending = tasks.where((t) => t.status == 'TODO').length;
    final inProgress = tasks.where((t) => t.status == 'IN_PROGRESS').length;
    final alta = tasks.where((t) => t.priority == 'A').length;
    final media = tasks.where((t) => t.priority == 'M').length;
    final baja = tasks.where((t) => t.priority == 'B').length;
    final progress = total == 0 ? 0.0 : done / total;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        _MetricSection(title: 'Resumen general', children: [
          _MetricRow(label: 'Total de tareas', value: '$total', icon: Icons.assignment_outlined, color: const Color(0xFF3B82F6)),
          _MetricRow(label: 'Completadas', value: '$done', icon: Icons.check_circle_outline_rounded, color: _kGreen),
          _MetricRow(label: 'En progreso', value: '$inProgress', icon: Icons.pending_outlined, color: const Color(0xFF3B82F6)),
          _MetricRow(label: 'Por hacer', value: '$pending', icon: Icons.radio_button_unchecked_rounded, color: _kSubtext),
          _MetricRow(label: 'Tasa de completado', value: '${(progress * 100).round()}%', icon: Icons.trending_up_rounded, color: const Color(0xFF8B5CF6), isHighlight: true),
        ]),
        const SizedBox(height: 16),
        _MetricSection(title: 'Por prioridad', children: [
          _MetricRow(label: 'Prioridad Alta', value: '$alta', icon: Icons.flag_rounded, color: const Color(0xFFEF4444)),
          _MetricRow(label: 'Prioridad Media', value: '$media', icon: Icons.flag_rounded, color: const Color(0xFFF59E0B)),
          _MetricRow(label: 'Prioridad Baja', value: '$baja', icon: Icons.flag_rounded, color: _kGreen),
        ]),
        if (_members.isNotEmpty) ...[
          const SizedBox(height: 16),
          _MetricSection(title: 'Equipo', children: [
            _MetricRow(label: 'Total de miembros', value: '${_members.length}', icon: Icons.people_outlined, color: const Color(0xFF8B5CF6)),
          ]),
        ],
      ],
    );
  }

  // ── CONFIG ────────────────────────────────────────────
  Widget _buildConfigTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        if (_workspaceCode != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Código de invitación', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _kText)),
                const SizedBox(height: 4),
                const Text('Comparte este código para que otros se unan al equipo.', style: TextStyle(fontSize: 12, color: _kSubtext)),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: _workspaceCode!));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Código copiado'), backgroundColor: _kGreen));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(color: _kGreenLight, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_workspaceCode!, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 6, color: _kGreenDark)),
                        const SizedBox(width: 12),
                        const Icon(Icons.copy_rounded, color: _kGreenDark, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(width: 36, height: 36, decoration: BoxDecoration(color: _kGreenLight, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.people_outlined, size: 18, color: _kGreen)),
                title: const Text('Gestionar miembros', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _kText)),
                trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFD1D5DB)),
                onTap: _showMembersSheet,
              ),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(width: 36, height: 36, decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.notifications_outlined, size: 18, color: Color(0xFFF59E0B))),
                title: const Text('Notificaciones', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _kText)),
                trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFD1D5DB)),
                onTap: () {},
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── WIDGETS ───────────────────────────────────────────

class _MetricCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  const _MetricCard({required this.value, required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 5),
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color, height: 1)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 9, color: _kSubtext), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _KanbanColumnHeader extends StatelessWidget {
  final String title;
  final int count;
  final Color color;
  const _KanbanColumnHeader({required this.title, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
            child: Text('$count', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceTaskCard extends StatelessWidget {
  final Task task;
  const _WorkspaceTaskCard({required this.task});

  @override
  Widget build(BuildContext context) {
    final isCompleted = task.status == 'DONE';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isCompleted ? _kGreenLight : const Color(0xFFF3F4F6), width: 1),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => _toggle(context),
            child: Container(
              width: 22, height: 22,
              decoration: BoxDecoration(
                color: isCompleted ? _kGreen : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: isCompleted ? _kGreen : const Color(0xFFD1D5DB), width: 1.5),
              ),
              child: isCompleted ? const Icon(Icons.check_rounded, size: 13, color: Colors.white) : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600,
                    color: isCompleted ? _kSubtext : _kText,
                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                    decorationColor: _kSubtext,
                  ),
                ),
                if (task.description != null && task.description!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(task.description!, style: const TextStyle(fontSize: 12, color: _kSubtext), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    _PriorityBadge(priority: task.priority),
                    if (task.dueDate != null) _DueDateChip(dueDate: task.dueDate!),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, size: 18, color: Color(0xFFADB5BD)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (v) {
              if (v == 'edit') showDialog(context: context, builder: (_) => CreateTaskModal(task: task));
              if (v == 'delete') _delete(context);
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 16), SizedBox(width: 8), Text('Editar', style: TextStyle(fontSize: 13))])),
              const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, size: 16, color: Color(0xFFEF4444)), SizedBox(width: 8), Text('Eliminar', style: TextStyle(fontSize: 13, color: Color(0xFFEF4444)))])),
            ],
          ),
        ],
      ),
    );
  }

  void _toggle(BuildContext context) {
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthSuccess) return;
    final newStatus = task.completed ? 'TODO' : 'DONE';
    context.read<TaskCubit>().updateTask(task.id, {'estado': newStatus}, authState.token);
  }

  void _delete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Eliminar tarea?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text('¿Deseas eliminar "${task.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () {
              final authState = context.read<AuthCubit>().state;
              if (authState is AuthSuccess) context.read<TaskCubit>().deleteTask(task.id, authState.token);
              Navigator.pop(ctx);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}

class _MetricSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _MetricSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(children: [Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _kText))]),
          ),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          ...children,
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool isHighlight;
  const _MetricRow({required this.label, required this.value, required this.icon, required this.color, this.isHighlight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isHighlight ? color.withOpacity(0.04) : null,
        border: const Border(bottom: BorderSide(color: Color(0xFFF9FAFB), width: 1)),
      ),
      child: Row(
        children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Icon(icon, size: 16, color: color)),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: _kSubtext))),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: isHighlight ? color : _kText)),
        ],
      ),
    );
  }
}

// ── PERSISTENT TAB BAR ────────────────────────────────

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _SliverTabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height + 1;
  @override
  double get maxExtent => tabBar.preferredSize.height + 1;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [tabBar, const Divider(height: 1, color: Color(0xFFF3F4F6))],
      ),
    );
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) => false;
}

// ── BADGES ────────────────────────────────────────────

class _PriorityBadge extends StatelessWidget {
  final String priority;
  const _PriorityBadge({required this.priority});

  @override
  Widget build(BuildContext context) {
    Color bg; Color text; String label;
    switch (priority) {
      case 'A': bg = const Color(0xFFFEE2E2); text = const Color(0xFFDC2626); label = 'Alta'; break;
      case 'M': bg = const Color(0xFFFEF3C7); text = const Color(0xFFD97706); label = 'Media'; break;
      default: bg = const Color(0xFFD1FAE5); text = const Color(0xFF059669); label = 'Baja';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: text)),
    );
  }
}

class _DueDateChip extends StatelessWidget {
  final String dueDate;
  const _DueDateChip({required this.dueDate});

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(dueDate);
    if (date == null) return const SizedBox.shrink();
    final diff = date.difference(DateTime.now()).inDays;
    Color bg; Color text; String label;
    if (diff < 0) { bg = const Color(0xFFFEE2E2); text = const Color(0xFFDC2626); label = 'Vencida'; }
    else if (diff == 0) { bg = const Color(0xFFFEF3C7); text = const Color(0xFFD97706); label = 'Hoy'; }
    else { bg = const Color(0xFFF3F4F6); text = const Color(0xFF6B7280); label = '${date.day}/${date.month}'; }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.calendar_today_outlined, size: 9, color: text),
        const SizedBox(width: 3),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: text)),
      ]),
    );
  }
}