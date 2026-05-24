import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../bloc/auth/auth_cubit.dart';
import '../bloc/auth/auth_state.dart';
import '../bloc/task/task_cubit.dart';
import '../bloc/category/category_cubit.dart';
import '../bloc/workspace/workspace_cubit.dart';
import '../data/api_provider.dart';
import 'login_screen.dart';

const _kGreen = Color(0xFF10B981);
const _kGreenDark = Color(0xFF059669);
const _kGreenLight = Color(0xFFD1FAE5);
const _kText = Color(0xFF111827);
const _kSubtext = Color(0xFF6B7280);
const _kBg = Color(0xFFF0F4F8);
const _kCard = Colors.white;

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _bioController = TextEditingController();

  String? _imageUrl;
  Uint8List? _selectedImageBytes;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _showEditForm = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthSuccess) return;
    setState(() => _isLoading = true);
    try {
      final api = ApiProvider();
      final profile = await api.fetchProfile(authState.token);
      _usernameController.text = profile['username'] ?? '';
      _emailController.text = profile['email'] ?? '';
      _bioController.text = profile['bio'] ?? '';
      _imageUrl = profile['imagen'];
      _selectedImageBytes = null;
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthSuccess) return;
    setState(() => _isSaving = true);
    try {
      final api = ApiProvider();
      await api.updateProfile(
        {
          'username': _usernameController.text.trim(),
          'email': _emailController.text.trim(),
          'bio': _bioController.text.trim(),
        },
        authState.token,
        imageBytes: _selectedImageBytes,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perfil actualizado'),
            backgroundColor: _kGreen,
          ),
        );
        setState(() => _showEditForm = false);
        await _loadProfile();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'),
              backgroundColor: const Color(0xFFEF4444)),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() => _selectedImageBytes = bytes);
    }
  }

  String _getFullImageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return 'http://127.0.0.1:8000$path';
  }

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Cerrar sesión?',
            style: TextStyle(fontWeight: FontWeight.w700, color: _kText)),
        content: const Text('¿Estás seguro de que quieres salir?',
            style: TextStyle(color: _kSubtext, fontSize: 14)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar',
                  style: TextStyle(color: _kSubtext))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_outlined,
              size: 18, color: _kText),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Perfil'),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _showEditForm = !_showEditForm),
            icon: Icon(
              _showEditForm
                  ? Icons.close_outlined
                  : Icons.edit_outlined,
              size: 16,
              color: _kGreen,
            ),
            label: Text(
              _showEditForm ? 'Cancelar' : 'Editar',
              style: const TextStyle(
                  color: _kGreen,
                  fontSize: 13,
                  fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: _kGreen))
          : _error != null
              ? _buildError()
              : RepaintBoundary(child: _buildBody()),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline,
              size: 48, color: Color(0xFFEF4444)),
          const SizedBox(height: 12),
          Text('Error: $_error',
              style: const TextStyle(fontSize: 13, color: _kSubtext)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: _kGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        children: [
          _buildAvatarSection(),
          const SizedBox(height: 16),
          _buildStatsRow(),
          const SizedBox(height: 16),
          if (_showEditForm) ...[
            _buildEditForm(),
            const SizedBox(height: 16),
          ],
          _buildMenuSection(),
          const SizedBox(height: 16),
          _buildPlanCard(),
          const SizedBox(height: 16),
          _buildActivitySection(),
          const SizedBox(height: 24),
          _buildSignOutButton(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── AVATAR ───────────────────────────────────────────
  Widget _buildAvatarSection() {
    ImageProvider? imageProvider;
    if (_selectedImageBytes != null) {
      imageProvider = MemoryImage(_selectedImageBytes!);
    } else if (_imageUrl != null && _imageUrl!.isNotEmpty) {
      imageProvider = NetworkImage(_getFullImageUrl(_imageUrl));
    }

    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _kGreenLight,
                border: Border.all(color: _kGreen, width: 2.5),
                image: imageProvider != null
                    ? DecorationImage(
                        image: imageProvider, fit: BoxFit.cover)
                    : null,
              ),
              child: imageProvider == null
                  ? const Icon(Icons.person_outline,
                      size: 40, color: _kGreen)
                  : null,
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: _kGreen,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.edit_outlined,
                      size: 12, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          _usernameController.text.isEmpty
              ? 'Usuario'
              : _usernameController.text,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _kText,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          _emailController.text,
          style: const TextStyle(fontSize: 13, color: _kSubtext),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: _kGreenLight,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.group_outlined, size: 13, color: _kGreenDark),
              SizedBox(width: 5),
              Text(
                'Miembro del equipo',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _kGreenDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── STATS ────────────────────────────────────────────
  Widget _buildStatsRow() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          _StatItem(
              icon: Icons.assignment_outlined, value: '24', label: 'Tareas'),
          _VerticalDivider(),
          _StatItem(
              icon: Icons.check_circle_outline,
              value: '16',
              label: 'Completadas'),
          _VerticalDivider(),
          _StatItem(
              icon: Icons.trending_up_outlined,
              value: '75%',
              label: 'Productividad'),
        ],
      ),
    );
  }

  // ── FORM DE EDICIÓN ──────────────────────────────────
  Widget _buildEditForm() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kGreenLight, width: 1.5),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Editar perfil',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _kText)),
            const SizedBox(height: 14),
            _buildField(
              controller: _usernameController,
              label: 'Nombre de usuario',
              icon: Icons.person_outline,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Requerido' : null,
            ),
            const SizedBox(height: 10),
            _buildField(
              controller: _emailController,
              label: 'Correo electrónico',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Requerido';
                if (!v.contains('@')) return 'Email inválido';
                return null;
              },
            ),
            const SizedBox(height: 10),
            _buildField(
              controller: _bioController,
              label: 'Biografía',
              icon: Icons.notes_outlined,
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _updateProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Guardar cambios',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      style: const TextStyle(
          fontSize: 14, fontWeight: FontWeight.w500, color: _kText),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 13, color: _kSubtext),
        prefixIcon: Icon(icon, size: 18, color: const Color(0xFFADB5BD)),
        filled: true,
        fillColor: _kBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _kGreen, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFFEF4444), width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }

  // ── MENÚ ─────────────────────────────────────────────
  Widget _buildMenuSection() {
    final items = [
      _MenuEntry(Icons.person_outline, 'Información personal', null),
      _MenuEntry(Icons.shield_outlined, 'Seguridad', null),
      _MenuEntry(Icons.notifications_outlined, 'Notificaciones', null),
      _MenuEntry(Icons.tune_outlined, 'Preferencias', null),
      _MenuEntry(Icons.language_outlined, 'Idioma', 'Español'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          final item = items[i];
          final isLast = i == items.length - 1;
          return Column(
            children: [
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                leading: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _kBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(item.icon, size: 17, color: _kSubtext),
                ),
                title: Text(item.label,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: _kText)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.trailing != null)
                      Text(item.trailing!,
                          style: const TextStyle(
                              fontSize: 13, color: _kSubtext)),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right,
                        size: 18, color: Color(0xFFD1D5DB)),
                  ],
                ),
                onTap: () {},
              ),
              if (!isLast)
                Divider(
                  height: 1,
                  indent: 64,
                  endIndent: 16,
                  color: Colors.grey.shade100,
                ),
            ],
          );
        }),
      ),
    );
  }

  // ── PLAN ─────────────────────────────────────────────
  Widget _buildPlanCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _kGreenLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.workspace_premium_outlined,
                size: 17, color: _kGreen),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Plan actual',
                    style:
                        TextStyle(fontSize: 11, color: _kSubtext)),
                SizedBox(height: 1),
                Text('Gratis',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _kText)),
              ],
            ),
          ),
          TextButton(
            onPressed: () {},
            style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6)),
            child: const Text('Ver detalles',
                style: TextStyle(
                    color: _kGreen,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ),
        ],
      ),
    );
  }

  // ── ACTIVIDAD ────────────────────────────────────────
  Widget _buildActivitySection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Actividad reciente',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _kText)),
              TextButton(
                onPressed: () {},
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                child: const Text('Ver todo',
                    style: TextStyle(
                        color: _kGreen,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ActivityItem(
            icon: Icons.check_box_outlined,
            title: 'Completaste 3 tareas',
            subtitle: 'Hoy, 10:30 AM',
          ),
          const SizedBox(height: 10),
          _ActivityItem(
            icon: Icons.group_outlined,
            title: 'Te uniste al equipo proyecto1',
            subtitle: '12 May, 9:15 AM',
          ),
        ],
      ),
    );
  }

  // ── CERRAR SESIÓN ────────────────────────────────────
  Widget _buildSignOutButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: _confirmSignOut,
        icon: const Icon(Icons.logout_outlined, size: 18),
        label: const Text('Cerrar sesión',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600)),
        style: ElevatedButton.styleFrom(
          backgroundColor: _kGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

// ── WIDGETS HELPERS ──────────────────────────────────

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _StatItem(
      {required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: _kGreen, size: 20),
          const SizedBox(height: 5),
          Text(value,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _kText)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 11, color: _kSubtext)),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 38, color: const Color(0xFFF3F4F6));
  }
}

class _ActivityItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _ActivityItem(
      {required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _kGreenLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _kGreen, size: 17),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _kText)),
              const SizedBox(height: 1),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 11, color: _kSubtext)),
            ],
          ),
        ),
      ],
    );
  }
}

class _MenuEntry {
  final IconData icon;
  final String label;
  final String? trailing;
  _MenuEntry(this.icon, this.label, this.trailing);
}