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
import 'metrics_screen.dart';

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
  List<dynamic> _members = [];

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
      _loadWorkspaceData();
      _loadMembers(authState.token);
    }
  }

  void _loadWorkspaceData() {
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

  Future<void> _loadMembers(String token) async {
    if (widget.workspaceId == null) return;
    try {
      final members = await context.read<WorkspaceCubit>().getWorkspaceMembers(widget.workspaceId!, token);
      setState(() => _members = members);
    } catch (_) {}
  }

  String get _workspaceName => _workspaceData?['nombre']?.toString() ?? 'Equipo';
  String get _workspaceEmoji => _workspaceData?['emoji']?.toString() ?? '🚀';
  String? get _workspaceCode => _workspaceData?['codigo']?.toString();

  @override
  Widget build(BuildContext context) {
    if (widget.workspaceId == null) {
      return const Center(
        child: Text('Selecciona un equipo', style: TextStyle(color: _kSubtext)),
      );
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
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _kGreenLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(child: Text(_workspaceEmoji, style: const TextStyle(fontSize: 24))),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _workspaceName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: _kText,
                          letterSpacing: -0.3,
                        ),
                      ),
                      if (_workspaceCode != null)
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: _workspaceCode!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Código copiado'),
                                backgroundColor: _kGreen,
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _kGreenLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _workspaceCode!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _kGreenDark,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.copy_rounded, size: 12, color: _kSubtext),
                            ],
                          ),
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
                    const Text(
                      'Progreso del equipo',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kSubtext),
                    ),
                    Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _kGreen),
                    ),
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
            const Text(
              'Miembros del equipo',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _kSubtext),
            ),
            TextButton(
              onPressed: () => _showMembersSheet(),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Ver todos',
                style: TextStyle(fontSize: 12, color: _kGreen, fontWeight: FontWeight.w600),
              ),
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
                  width: 36,
                  height: 36,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: _kGreenLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Center(
                    child: Text(
                      '+${_members.length - 5}',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _kGreenDark),
                    ),
                  ),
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
      width: 36,
      height: 36,
      margin: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(
        color: _kGreenLight,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        image: (imageUrl != null && imageUrl.isNotEmpty)
            ? DecorationImage(
                image: NetworkImage(
                  imageUrl.startsWith('http') ? imageUrl : 'http://127.0.0.1:8000$imageUrl',
                ),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: (imageUrl == null || imageUrl.isEmpty)
          ? Center(
              child: Text(
                initial,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _kGreenDark),
              ),
            )
          : null,
    );
  }

  void _showMembersSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Miembros (${_members.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kText),
            ),
            const SizedBox(height: 12),
            ..._members.map((m) {
              final member = m is Map ? m : {};
              final username = member['username']?.toString() ?? member['user']?.toString() ?? 'Usuario';
              final rol = member['rol']?.toString() ?? 'Miembro';
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: _kGreenLight,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      username.isNotEmpty ? username[0].toUpperCase() : '?',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _kGreenDark),
                    ),
                  ),
                ),
                title: Text(
                  username,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kText),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: rol.toLowerCase() == 'admin' ? _kGreenLight : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    rol,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: rol.toLowerCase() == 'admin' ? _kGreenDark : _kSubtext,
                    ),
                  ),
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
          MetricsScreen(workspaceId: widget.workspaceId!),
          _buildConfigTab(),
        ],
      ),
    );
  }

  // ── KANBAN CON 3 COLUMNAS ────────────────────────────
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
      return _buildEmptyKanban();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;
        
        if (isWide) {
          // PC: 3 columnas horizontales
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildKanbanColumn('Por hacer', todo, const Color(0xFF6B7280))),
              const SizedBox(width: 12),
              Expanded(child: _buildKanbanColumn('En progreso', inProgress, const Color(0xFF3B82F6))),
              const SizedBox(width: 12),
              Expanded(child: _buildKanbanColumn('Completadas', done, _kGreen)),
            ],
          );
        } else {
          // Móvil: Lista vertical
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildKanbanColumn('Por hacer', todo, const Color(0xFF6B7280)),
              const SizedBox(height: 16),
              _buildKanbanColumn('En progreso', inProgress, const Color(0xFF3B82F6)),
              const SizedBox(height: 16),
              _buildKanbanColumn('Completadas', done, _kGreen),
            ],
          );
        }
      },
    );
  }

  Widget _buildEmptyKanban() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _kGreenLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.task_outlined, size: 32, color: _kGreen),
          ),
          const SizedBox(height: 16),
          const Text(
            'Sin tareas aún',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kText),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pulsa + para crear la primera tarea del equipo',
            style: TextStyle(fontSize: 13, color: _kSubtext),
          ),
        ],
      ),
    );
  }

  Widget _buildKanbanColumn(String title, List<Task> tasks, Color color) {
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
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${tasks.length}',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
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
              itemBuilder: (context, index) => _KanbanTaskCard(task: tasks[index]),
            ),
        ],
      ),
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
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Código de invitación',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _kText),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Comparte este código para que otros se unan al equipo.',
                  style: TextStyle(fontSize: 12, color: _kSubtext),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: _workspaceCode!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Código copiado'),
                        backgroundColor: _kGreen,
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                      color: _kGreenLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _workspaceCode!,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 6,
                            color: _kGreenDark,
                          ),
                        ),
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
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
          ),
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _kGreenLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.people_outlined, size: 18, color: _kGreen),
                ),
                title: const Text(
                  'Gestionar miembros',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _kText),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFD1D5DB)),
                onTap: _showMembersSheet,
              ),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  child: const Icon(Icons.notifications_outlined, size: 18, color: Color(0xFFF59E0B)),
                ),
                title: const Text(
                  'Notificaciones',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _kText),
                ),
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

// ── KANBAN TASK CARD ──────────────────────────────────
class _KanbanTaskCard extends StatelessWidget {
  final Task task;
  const _KanbanTaskCard({required this.task});

  @override
  Widget build(BuildContext context) {
    final isCompleted = task.status == 'DONE';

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

// ── METRIC CARD ─────────────────────────────────────────
class _MetricCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  const _MetricCard({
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
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 5),
            Text(
              value,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color, height: 1),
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