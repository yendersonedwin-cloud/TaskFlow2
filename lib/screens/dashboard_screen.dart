import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'login_screen.dart';
import 'create_task_modal.dart';
import 'views/my_day_screen.dart';
import 'views/upcoming_tasks_screen.dart';
import 'views/completed_screen.dart';
import 'views/category_screen.dart';
import 'views/workspace_list_screen.dart';
import 'views/workspace_screen.dart';
import 'profile_screen.dart';
import '../bloc/auth/auth_cubit.dart';
import '../bloc/task/task_cubit.dart';
import '../bloc/auth/auth_state.dart';
import '../bloc/category/category_cubit.dart';
import '../bloc/category/category_state.dart';
import '../models/category_model.dart';
import '../bloc/workspace/workspace_cubit.dart';
import '../bloc/workspace/workspace_state.dart';

const _kGreen = Color(0xFF10B981);
const _kGreenDark = Color(0xFF059669);
const _kGreenLight = Color(0xFFD1FAE5);
const _kBg = Color(0xFFF0F4F8);
const _kText = Color(0xFF111827);
const _kSubtext = Color(0xFF6B7280);

enum CurrentView { myDay, upcomingTasks, completed, category, workspaceList, workspace }

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  CurrentView _currentView = CurrentView.myDay;
  int? _selectedCategoryId;
  int? _selectedWorkspaceId;
  String? _selectedCategoryName;
  String? _selectedWorkspaceName;
  int _bottomNavIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  void _loadInitialData() {
    final authState = context.read<AuthCubit>().state;
    if (authState is AuthSuccess) {
      context.read<CategoryCubit>().loadCategories(authState.token);
      try {
        context.read<WorkspaceCubit>().loadWorkspaces(authState.token);
      } catch (_) {}
    }
  }

  void _changeView(CurrentView newView, {int? categoryId, int? workspaceId, String? categoryName, String? workspaceName}) {
    _applyViewChange(newView, categoryId: categoryId, workspaceId: workspaceId, categoryName: categoryName, workspaceName: workspaceName);
    Navigator.pop(context);
  }

  void _changeViewNoDrawer(CurrentView newView, {int? categoryId, int? workspaceId, String? categoryName, String? workspaceName}) {
    _applyViewChange(newView, categoryId: categoryId, workspaceId: workspaceId, categoryName: categoryName, workspaceName: workspaceName);
  }

  void _applyViewChange(CurrentView newView, {int? categoryId, int? workspaceId, String? categoryName, String? workspaceName}) {
    final authState = context.read<AuthCubit>().state;
    if (authState is AuthSuccess) {
      final token = authState.token;
      final taskCubit = context.read<TaskCubit>();
      switch (newView) {
        case CurrentView.myDay:
          taskCubit.loadPersonalTasks(token);
          break;
        case CurrentView.upcomingTasks:
          taskCubit.loadUpcomingTasks(token);
          break;
        case CurrentView.completed:
          taskCubit.loadCompletedTasks(token);
          break;
        case CurrentView.workspace:
          if (workspaceId != null) taskCubit.loadWorkspaceTasks(workspaceId, token);
          break;
        case CurrentView.workspaceList:
          context.read<WorkspaceCubit>().loadWorkspaces(token);
          break;
        case CurrentView.category:
          taskCubit.emitLoading();
          break;
      }
    }
    setState(() {
      _currentView = newView;
      _selectedCategoryId = categoryId;
      _selectedWorkspaceId = workspaceId;
      _selectedCategoryName = categoryName;
      _selectedWorkspaceName = workspaceName;
    });
  }

  String _getViewTitle() {
    switch (_currentView) {
      case CurrentView.myDay: return 'Inicio';
      case CurrentView.upcomingTasks: return 'Mis Tareas';
      case CurrentView.completed: return 'Completadas';
      case CurrentView.category: return _selectedCategoryName ?? 'Categoría';
      case CurrentView.workspaceList: return 'Equipos';
      case CurrentView.workspace: return _selectedWorkspaceName ?? 'Equipo';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: _buildAppBar(),
      drawer: _buildDrawer(),
      body: RepaintBoundary(child: _buildMainContent()),
      bottomNavigationBar: _buildBottomAppBar(),
      floatingActionButton: _buildFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(_getViewTitle()),
      backgroundColor: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.white,
      iconTheme: const IconThemeData(color: _kText),
      actions: [
        Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined, size: 22),
              onPressed: () {},
              color: _kText,
            ),
            Positioned(
              right: 10,
              top: 10,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: _kGreen,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ── BOTTOM NAV ────────────────────────────────────────
  Widget _buildBottomAppBar() {
    return BottomAppBar(
      color: Colors.white,
      elevation: 16,
      surfaceTintColor: Colors.white,
      shadowColor: Colors.black.withOpacity(0.08),
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      height: 64,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.home_outlined, Icons.home_rounded, 'Inicio', 0, () {
            setState(() => _bottomNavIndex = 0);
            _changeViewNoDrawer(CurrentView.myDay);
          }),
          _navItem(Icons.check_box_outlined, Icons.check_box_rounded, 'Tareas', 1, () {
            setState(() => _bottomNavIndex = 1);
            _changeViewNoDrawer(CurrentView.upcomingTasks);
          }),
          const SizedBox(width: 56),
          _navItem(Icons.group_outlined, Icons.group_rounded, 'Equipos', 2, () {
            setState(() => _bottomNavIndex = 2);
            _changeViewNoDrawer(CurrentView.workspaceList);
          }),
          _navItem(Icons.person_outline, Icons.person_rounded, 'Perfil', 3, () {
            setState(() => _bottomNavIndex = 3);
            Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
          }),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, IconData activeIcon, String label, int index, VoidCallback onTap) {
    final isActive = _bottomNavIndex == index;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? _kGreen : const Color(0xFFADB5BD),
              size: 22,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive ? _kGreen : const Color(0xFFADB5BD),
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFAB() {
    return FloatingActionButton(
      onPressed: () => showDialog(
        context: context,
        builder: (context) => const CreateTaskModal(),
      ),
      backgroundColor: _kGreen,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: const Icon(Icons.add_rounded, size: 28),
    );
  }

  // ── DRAWER ────────────────────────────────────────────
  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      width: 290,
      child: Column(
        children: [
          _buildDrawerHeader(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _buildSectionLabel('GENERAL'),
                _buildMenuItem(icon: Icons.home_rounded, label: 'Inicio', isSelected: _currentView == CurrentView.myDay, onTap: () => _changeView(CurrentView.myDay)),
                _buildMenuItem(icon: Icons.check_box_rounded, label: 'Mis Tareas', isSelected: _currentView == CurrentView.upcomingTasks, onTap: () => _changeView(CurrentView.upcomingTasks)),
                _buildMenuItem(icon: Icons.check_circle_rounded, label: 'Completadas', isSelected: _currentView == CurrentView.completed, onTap: () => _changeView(CurrentView.completed)),
                const SizedBox(height: 8),
                _buildDivider(),
                const SizedBox(height: 8),
                _buildSectionLabel('CATEGORÍAS', action: IconButton(
                  icon: const Icon(Icons.add_rounded, size: 16, color: _kSubtext),
                  onPressed: () { Navigator.pop(context); _showCreateCategoryDialog(); },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                )),
                _buildCategoriesSection(),
                const SizedBox(height: 8),
                _buildDivider(),
                const SizedBox(height: 8),
                _buildSectionLabel('EQUIPOS', action: IconButton(
                  icon: const Icon(Icons.add_rounded, size: 16, color: _kSubtext),
                  onPressed: () { Navigator.pop(context); _showCreateWorkspaceDialog(); },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                )),
                _buildWorkspacesDrawerSection(),
                const SizedBox(height: 16),
              ],
            ),
          ),
          _buildDivider(),
          _buildDrawerFooter(),
        ],
      ),
    );
  }

  Widget _buildDrawerHeader() {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        String username = 'Usuario';
        if (state is AuthSuccess && state.userId > 0) username = 'Usuario ${state.userId}';
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 52, 20, 16),
          decoration: const BoxDecoration(color: Colors.white),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_kGreen, _kGreenDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.task_alt_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TaskFlow',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _kText, letterSpacing: -0.5),
                    ),
                    Text(
                      'Hola, $username 👋',
                      style: const TextStyle(fontSize: 12, color: _kSubtext),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionLabel(String label, {Widget? action}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.grey.shade400, letterSpacing: 1.0),
            ),
          ),
          if (action != null) action,
        ],
      ),
    );
  }

  Widget _buildDivider() => const Divider(height: 1, color: Color(0xFFF3F4F6), indent: 16, endIndent: 16);

  Widget _buildCategoriesSection() {
    return BlocBuilder<CategoryCubit, CategoryState>(
      builder: (context, state) {
        if (state is CategoryLoading) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: _kGreen))),
          );
        }
        if (state is CategoryLoaded) {
          if (state.categories.isEmpty) {
            return _buildEmptyDrawerItem('Sin categorías aún');
          }
          return Column(children: state.categories.map((cat) => _buildCategoryItem(cat)).toList());
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildEmptyDrawerItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Text(text, style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
    );
  }

  Widget _buildCategoryItem(Category category) {
    final isSelected = _currentView == CurrentView.category && _selectedCategoryId == category.id;
    Color dotColor = Colors.grey;
    try {
      final colorString = category.color.trim().replaceAll('#', '');
      final hex = colorString.length == 6 ? 'FF$colorString' : colorString;
      dotColor = Color(int.parse(hex, radix: 16));
    } catch (_) {}

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(left: 16, right: 8),
      leading: Container(
        width: 10, height: 10,
        decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
      ),
      title: Text(
        category.name,
        style: TextStyle(fontSize: 13, color: isSelected ? _kGreen : _kText, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(onTap: () => _showEditCategoryModal(context, category), borderRadius: BorderRadius.circular(6), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.edit_outlined, size: 13, color: _kSubtext))),
          InkWell(onTap: () => _confirmDeleteCategory(context, category), borderRadius: BorderRadius.circular(6), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.delete_outline, size: 13, color: Color(0xFFEF4444)))),
        ],
      ),
      selected: isSelected,
      selectedTileColor: _kGreenLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onTap: () => _changeView(CurrentView.category, categoryId: category.id, categoryName: category.name),
    );
  }

  Widget _buildWorkspacesDrawerSection() {
    return BlocBuilder<WorkspaceCubit, WorkspaceState>(
      builder: (context, state) {
        // Ver todos
        final items = <Widget>[
          _buildMenuItem(
            icon: Icons.grid_view_rounded,
            label: 'Ver todos los equipos',
            isSelected: _currentView == CurrentView.workspaceList,
            onTap: () => _changeView(CurrentView.workspaceList),
          ),
          _buildMenuItem(
            icon: Icons.login_rounded,
            label: 'Unirse con código',
            isSelected: false,
            onTap: () { Navigator.pop(context); _showJoinWorkspaceDialog(); },
            iconColor: _kSubtext,
          ),
        ];

        if (state is WorkspaceLoaded && state.workspaces.isNotEmpty) {
          for (final w in state.workspaces) {
            final id = (w is Map && w['id'] is int) ? w['id'] as int : null;
            final nombre = (w is Map && w['nombre'] != null) ? w['nombre'].toString() : 'Workspace';
            final emoji = (w is Map && w['emoji'] != null) ? w['emoji'].toString() : '🚀';
            items.add(ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: Container(
                width: 28, height: 28,
                decoration: BoxDecoration(color: _kGreenLight, borderRadius: BorderRadius.circular(8)),
                child: Center(child: Text(emoji, style: const TextStyle(fontSize: 14))),
              ),
              title: Text(nombre, style: const TextStyle(fontSize: 13, color: _kText), maxLines: 1, overflow: TextOverflow.ellipsis),
              selected: _currentView == CurrentView.workspace && _selectedWorkspaceId == id,
              selectedTileColor: _kGreenLight,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              onTap: () => _changeView(CurrentView.workspace, workspaceId: id, workspaceName: nombre),
            ));
          }
        }

        return Column(children: items);
      },
    );
  }

  Widget _buildMenuItem({required IconData icon, required String label, required bool isSelected, required VoidCallback onTap, Color? iconColor}) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: Icon(icon, size: 18, color: isSelected ? _kGreen : (iconColor ?? _kSubtext)),
      title: Text(
        label,
        style: TextStyle(fontSize: 13, color: isSelected ? _kGreen : _kText, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400),
      ),
      selected: isSelected,
      selectedTileColor: _kGreenLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onTap: onTap,
    );
  }

  Widget _buildDrawerFooter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 28),
      child: Column(
        children: [
          _buildMenuItem(icon: Icons.person_outline, label: 'Mi Perfil', isSelected: false, onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
          }),
          _buildMenuItem(icon: Icons.settings_outlined, label: 'Configuración', isSelected: false, onTap: () => Navigator.pop(context)),
          ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            leading: const Icon(Icons.logout_rounded, size: 18, color: Color(0xFFEF4444)),
            title: const Text('Cerrar sesión', style: TextStyle(fontSize: 13, color: Color(0xFFEF4444), fontWeight: FontWeight.w500)),
            onTap: () { Navigator.pop(context); _confirmSignOut(); },
          ),
        ],
      ),
    );
  }

  // ── MAIN CONTENT ──────────────────────────────────────
  Widget _buildMainContent() {
    switch (_currentView) {
      case CurrentView.myDay: return const MyDayScreen();
      case CurrentView.upcomingTasks: return const UpcomingTasksScreen();
      case CurrentView.completed: return const CompletedScreen();
      case CurrentView.category: return CategoryScreen(categoryId: _selectedCategoryId!);
      case CurrentView.workspaceList: return WorkspaceListScreen(
        onWorkspaceTap: (id, name) {
          _changeViewNoDrawer(CurrentView.workspace, workspaceId: id, workspaceName: name);
          setState(() => _bottomNavIndex = 2);
        },
      );
      case CurrentView.workspace: return WorkspaceScreen(workspaceId: _selectedWorkspaceId);
    }
  }

  // ── DIALOGS ───────────────────────────────────────────
  void _showEditCategoryModal(BuildContext context, Category category) {
    final nameController = TextEditingController(text: category.name);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Editar categoría', style: TextStyle(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: nameController,
          decoration: InputDecoration(labelText: 'Nombre', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _kGreen, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () {
              final authState = context.read<AuthCubit>().state;
              if (authState is AuthSuccess) {
                context.read<CategoryCubit>().updateCategory(category.id, nameController.text, category.color, authState.token);
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCategory(BuildContext context, Category category) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Eliminar categoría?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text('¿Deseas eliminar "${category.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          TextButton(
            onPressed: () {
              final authState = context.read<AuthCubit>().state;
              if (authState is AuthSuccess) {
                context.read<CategoryCubit>().deleteCategory(category.id, authState.token);
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('Eliminar', style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );
  }

  void _showCreateCategoryDialog() {
    final nameController = TextEditingController();
    String selectedColorHex = 'FF6B6B';
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) {
          final palette = [
            {'name': 'Rojo', 'hex': 'FF6B6B'}, {'name': 'Azul', 'hex': '4D8AFF'},
            {'name': 'Verde', 'hex': '34D399'}, {'name': 'Amarillo', 'hex': 'FACC15'},
            {'name': 'Morado', 'hex': '8B5CF6'}, {'name': 'Naranja', 'hex': 'FF8A4C'},
          ];
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Nueva categoría', style: TextStyle(fontWeight: FontWeight.w700)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameController, decoration: InputDecoration(labelText: 'Nombre', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 16),
                Row(
                  children: palette.map((p) {
                    final hex = p['hex']!;
                    final isSelected = selectedColorHex.toUpperCase() == hex.toUpperCase();
                    Color color;
                    try { color = Color(int.parse('0xFF$hex')); } catch (_) { color = Colors.grey; }
                    return GestureDetector(
                      onTap: () => setModalState(() => selectedColorHex = hex),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        width: 30, height: 30,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: isSelected ? Border.all(color: Colors.black45, width: 2) : null),
                        child: isSelected ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _kGreen, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                onPressed: () {
                  final name = nameController.text.trim();
                  if (name.isEmpty) return;
                  final authState = context.read<AuthCubit>().state;
                  if (authState is AuthSuccess) {
                    context.read<CategoryCubit>().createCategory(name, selectedColorHex.replaceAll('#', '').toUpperCase(), authState.token);
                  }
                  Navigator.pop(dialogContext);
                },
                child: const Text('Crear'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showCreateWorkspaceDialog() {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    bool isLoading = false;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Crear equipo', style: TextStyle(fontWeight: FontWeight.w700)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: InputDecoration(labelText: 'Nombre del equipo', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
              const SizedBox(height: 12),
              TextField(controller: descController, decoration: InputDecoration(labelText: 'Descripción', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), maxLines: 2),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _kGreen, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              onPressed: isLoading ? null : () async {
                final name = nameController.text.trim();
                final desc = descController.text.trim();
                if (name.isEmpty) return;
                final authState = context.read<AuthCubit>().state;
                if (authState is! AuthSuccess) return;
                setModalState(() => isLoading = true);
                try {
                  final success = await context.read<WorkspaceCubit>().createWorkspace(name, desc, authState.token);
                  setModalState(() => isLoading = false);
                  if (success) {
                    await context.read<WorkspaceCubit>().loadWorkspaces(authState.token);
                    Navigator.pop(dialogContext);
                  }
                } catch (_) { setModalState(() => isLoading = false); }
              },
              child: isLoading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Crear'),
            ),
          ],
        ),
      ),
    );
  }

  void _showJoinWorkspaceDialog() {
    final codeController = TextEditingController();
    bool isLoading = false;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Unirse con código', style: TextStyle(fontWeight: FontWeight.w700)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ingresa el código que te compartió el administrador del equipo.', style: TextStyle(fontSize: 13, color: _kSubtext)),
              const SizedBox(height: 12),
              TextField(
                controller: codeController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Código de acceso',
                  prefixIcon: const Icon(Icons.tag_rounded, size: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _kGreen, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              onPressed: isLoading ? null : () async {
                final code = codeController.text.trim();
                if (code.isEmpty) return;
                final authState = context.read<AuthCubit>().state;
                if (authState is! AuthSuccess) return;
                setModalState(() => isLoading = true);
                try {
                  final success = await context.read<WorkspaceCubit>().joinWorkspace(code, authState.token);
                  setModalState(() => isLoading = false);
                  if (success) {
                    await context.read<WorkspaceCubit>().loadWorkspaces(authState.token);
                    Navigator.pop(dialogContext);
                  }
                } catch (_) { setModalState(() => isLoading = false); }
              },
              child: isLoading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Unirse'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Cerrar sesión?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('¿Estás seguro de que quieres salir?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () {
              try { context.read<TaskCubit>().reset(); } catch (_) {}
              try { context.read<CategoryCubit>().reset(); } catch (_) {}
              try { context.read<WorkspaceCubit>().reset(); } catch (_) {}
              context.read<AuthCubit>().logout();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }
}
