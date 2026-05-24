import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/auth/auth_cubit.dart';
import '../../bloc/auth/auth_state.dart';
import '../../bloc/workspace/workspace_cubit.dart';
import '../../bloc/workspace/workspace_state.dart';

const _kGreen = Color(0xFF10B981);
const _kGreenDark = Color(0xFF059669);
const _kGreenLight = Color(0xFFD1FAE5);
const _kBg = Color(0xFFF0F4F8);
const _kText = Color(0xFF111827);
const _kSubtext = Color(0xFF6B7280);

/// Pantalla que lista todos los workspaces del usuario con opción de crear o unirse.
class WorkspaceListScreen extends StatefulWidget {
  /// Callback cuando el usuario toca un workspace para entrar en él.
  final void Function(int id, String name)? onWorkspaceTap;

  const WorkspaceListScreen({super.key, this.onWorkspaceTap});

  @override
  State<WorkspaceListScreen> createState() => _WorkspaceListScreenState();
}

class _WorkspaceListScreenState extends State<WorkspaceListScreen> {
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final authState = context.read<AuthCubit>().state;
    if (authState is AuthSuccess) {
      context.read<WorkspaceCubit>().loadWorkspaces(authState.token);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _kBg,
      child: BlocBuilder<WorkspaceCubit, WorkspaceState>(
        builder: (context, state) {
          return CustomScrollView(
            slivers: [
              // ── Hero banner ──
              SliverToBoxAdapter(child: _buildHeroBanner()),
              // ── Acciones rápidas ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: Row(
                    children: [
                      Expanded(child: _ActionButton(
                        icon: Icons.add_rounded,
                        label: 'Crear equipo',
                        onTap: _showCreateDialog,
                        primary: true,
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: _ActionButton(
                        icon: Icons.login_rounded,
                        label: 'Unirse con código',
                        onTap: _showJoinDialog,
                        primary: false,
                      )),
                    ],
                  ),
                ),
              ),
              // ── Lista ──
              if (state is WorkspaceLoading)
                const SliverFillRemaining(child: Center(child: CircularProgressIndicator(color: _kGreen)))
              else if (state is WorkspaceError)
                SliverFillRemaining(child: _buildError(state.message))
              else if (state is WorkspaceLoaded && state.workspaces.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                    child: Row(
                      children: [
                        const Text('Mis Equipos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kText)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: _kGreenLight, borderRadius: BorderRadius.circular(8)),
                          child: Text('${state.workspaces.length}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _kGreenDark)),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) => _WorkspaceCard(
                        workspace: state.workspaces[i],
                        onTap: () {
                          final w = state.workspaces[i];
                          final id = (w is Map && w['id'] is int) ? w['id'] as int : null;
                          final nombre = (w is Map && w['nombre'] != null) ? w['nombre'].toString() : 'Equipo';
                          if (id != null && widget.onWorkspaceTap != null) {
                            widget.onWorkspaceTap!(id, nombre);
                          }
                        },
                      ),
                      childCount: state.workspaces.length,
                    ),
                  ),
                ),
              ] else
                SliverFillRemaining(child: _buildEmpty()),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_kGreen, _kGreenDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Mis Equipos', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                const SizedBox(height: 4),
                Text('Colabora con tu equipo\ny alcanza tus metas', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13, height: 1.4)),
              ],
            ),
          ),
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.groups_rounded, color: Colors.white, size: 28),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(color: _kGreenLight, borderRadius: BorderRadius.circular(24)),
              child: const Icon(Icons.groups_outlined, size: 40, color: _kGreen),
            ),
            const SizedBox(height: 20),
            const Text('Sin equipos aún', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _kText)),
            const SizedBox(height: 8),
            Text('Crea tu primer equipo o únete a uno con un código de acceso.', style: const TextStyle(fontSize: 13, color: _kSubtext), textAlign: TextAlign.center),
          ],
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
          Text(message, style: const TextStyle(fontSize: 13, color: _kSubtext), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _reload,
            style: ElevatedButton.styleFrom(backgroundColor: _kGreen, foregroundColor: Colors.white),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  // ── DIALOGS ──────────────────────────────────────────
  void _showCreateDialog() {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    bool isLoading = false;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setS) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(gradient: const LinearGradient(colors: [_kGreen, _kGreenDark], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    const Text('Crear equipo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _kText)),
                  ],
                ),
                const SizedBox(height: 20),
                _buildTextField(nameController, 'Nombre del equipo', Icons.groups_rounded),
                const SizedBox(height: 12),
                _buildTextField(descController, 'Descripción (opcional)', Icons.notes_rounded, maxLines: 2),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                        child: const Text('Cancelar', style: TextStyle(color: _kSubtext)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kGreen, foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        onPressed: isLoading ? null : () async {
                          final name = nameController.text.trim();
                          if (name.isEmpty) return;
                          final authState = context.read<AuthCubit>().state;
                          if (authState is! AuthSuccess) return;
                          setS(() => isLoading = true);
                          try {
                            final success = await context.read<WorkspaceCubit>().createWorkspace(name, descController.text.trim(), authState.token);
                            setS(() => isLoading = false);
                            if (success) {
                              await context.read<WorkspaceCubit>().loadWorkspaces(authState.token);
                              Navigator.pop(dialogContext);
                            }
                          } catch (_) { setS(() => isLoading = false); }
                        },
                        child: isLoading
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Crear equipo', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showJoinDialog() {
    final codeController = TextEditingController();
    bool isLoading = false;
    bool hasError = false;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setS) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(color: _kGreenLight, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.login_rounded, color: _kGreen, size: 22),
                    ),
                    const SizedBox(width: 12),
                    const Text('Unirse con código', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _kText)),
                  ],
                ),
                const SizedBox(height: 8),
                Text('El administrador del equipo puede compartirte el código de acceso.', style: const TextStyle(fontSize: 13, color: _kSubtext)),
                const SizedBox(height: 20),
                TextFormField(
                  controller: codeController,
                  textCapitalization: TextCapitalization.characters,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 8, color: _kText),
                  inputFormatters: [LengthLimitingTextInputFormatter(8)],
                  decoration: InputDecoration(
                    hintText: 'ABC123',
                    hintStyle: TextStyle(color: Colors.grey.shade300, fontSize: 22, letterSpacing: 8),
                    filled: true,
                    fillColor: _kBg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _kGreen, width: 2)),
                    errorText: hasError ? 'Código inválido o equipo no encontrado' : null,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(child: TextButton(onPressed: () => Navigator.pop(dialogContext), style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)), child: const Text('Cancelar', style: TextStyle(color: _kSubtext)))),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kGreen, foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        onPressed: isLoading ? null : () async {
                          final code = codeController.text.trim();
                          if (code.isEmpty) return;
                          final authState = context.read<AuthCubit>().state;
                          if (authState is! AuthSuccess) return;
                          setS(() { isLoading = true; hasError = false; });
                          try {
                            final success = await context.read<WorkspaceCubit>().joinWorkspace(code, authState.token);
                            if (success) {
                              await context.read<WorkspaceCubit>().loadWorkspaces(authState.token);
                              Navigator.pop(dialogContext);
                            } else {
                              setS(() { isLoading = false; hasError = true; });
                            }
                          } catch (_) { setS(() { isLoading = false; hasError = true; }); }
                        },
                        child: isLoading
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Unirse', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 14, color: _kText),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 13, color: _kSubtext),
        prefixIcon: Icon(icon, size: 18, color: const Color(0xFFADB5BD)),
        filled: true,
        fillColor: _kBg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _kGreen, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

// ── ACTION BUTTON ──────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  const _ActionButton({required this.icon, required this.label, required this.onTap, required this.primary});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: primary ? _kGreen : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: primary ? null : Border.all(color: const Color(0xFFE5E7EB), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: primary ? Colors.white : _kGreen),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: primary ? Colors.white : _kGreen)),
          ],
        ),
      ),
    );
  }
}

// ── WORKSPACE CARD ─────────────────────────────────────
class _WorkspaceCard extends StatelessWidget {
  final dynamic workspace;
  final VoidCallback onTap;

  const _WorkspaceCard({required this.workspace, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final w = workspace as Map;
    final nombre = w['nombre']?.toString() ?? 'Equipo';
    final descripcion = w['descripcion']?.toString() ?? '';
    final emoji = w['emoji']?.toString() ?? '🚀';
    final codigo = w['codigo']?.toString();
    final miembros = w['miembros'];
    int memberCount = 0;
    if (miembros is List) memberCount = miembros.length;
    else if (miembros is int) memberCount = miembros;

    // Colores de fondo para el ícono según índice (alternados)
    final colors = [
      const Color(0xFFD1FAE5), const Color(0xFFDBEAFE),
      const Color(0xFFFCE7F3), const Color(0xFFFEF3C7),
    ];
    final hash = nombre.hashCode.abs() % colors.length;
    final iconBg = colors[hash];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
        ),
        child: Row(
          children: [
            // Emoji / avatar
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(14)),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 24))),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nombre, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _kText), maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (descripcion.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(descripcion, style: const TextStyle(fontSize: 12, color: _kSubtext), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (memberCount > 0) ...[
                        const Icon(Icons.people_outline_rounded, size: 13, color: _kSubtext),
                        const SizedBox(width: 4),
                        Text('$memberCount miembro${memberCount == 1 ? '' : 's'}', style: const TextStyle(fontSize: 11, color: _kSubtext)),
                        const SizedBox(width: 10),
                      ],
                      if (codigo != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: _kGreenLight, borderRadius: BorderRadius.circular(6)),
                          child: Text(codigo, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _kGreenDark, letterSpacing: 1)),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFFD1D5DB), size: 22),
          ],
        ),
      ),
    );
  }
}