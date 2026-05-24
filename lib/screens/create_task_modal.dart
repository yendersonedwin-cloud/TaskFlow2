import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth/auth_cubit.dart';
import '../bloc/auth/auth_state.dart';
import '../bloc/task/task_cubit.dart';
import '../bloc/category/category_cubit.dart';
import '../bloc/category/category_state.dart';
import '../bloc/workspace/workspace_cubit.dart';
import '../bloc/workspace/workspace_state.dart';
import '../models/task_model.dart';

const _kGreen = Color(0xFF10B981);
const _kGreenDark = Color(0xFF059669);
const _kGreenLight = Color(0xFFD1FAE5);
const _kBg = Color(0xFFF8FAFC);
const _kText = Color(0xFF111827);
const _kSubtext = Color(0xFF6B7280);

class CreateTaskModal extends StatefulWidget {
  final Task? task; // si viene con task → modo edición

  const CreateTaskModal({super.key, this.task});

  @override
  State<CreateTaskModal> createState() => _CreateTaskModalState();
}

class _CreateTaskModalState extends State<CreateTaskModal> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  String _priority = 'M';
  String _status = 'TODO';
  int? _categoryId;
  int? _workspaceId;
  DateTime? _dueDate;
  bool _isLoading = false;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final t = widget.task!;
      _titleController.text = t.title;
      _descController.text = t.description ?? '';
      _priority = t.priority;
      _status = t.status;
      _categoryId = t.categoryId;
      _workspaceId = t.workspaceId;
      if (t.dueDate != null) _dueDate = DateTime.tryParse(t.dueDate!);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El título es obligatorio'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthSuccess) return;

    setState(() => _isLoading = true);
    try {
      final data = {
        'titulo': title,
        'descripcion': _descController.text.trim(),
        'prioridad': _priority,
        'estado': _status,
        if (_categoryId != null) 'categoria': _categoryId,
        if (_workspaceId != null) 'workspace': _workspaceId,
        if (_dueDate != null)
          'fecha_limite': _dueDate!.toIso8601String().split('T').first,
      };
      if (_isEditing) {
        await context.read<TaskCubit>().updateTask(
          widget.task!.id,
          data,
          authState.token,
        );
      } else {
        await context.read<TaskCubit>().createTask(data, authState.token);
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Header ──
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_kGreen, _kGreenDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _isEditing ? Icons.edit_rounded : Icons.add_task_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing ? 'Editar tarea' : 'Nueva tarea',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _kText,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          _isEditing
                              ? 'Modifica los detalles'
                              : 'Añade una nueva tarea',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _kSubtext,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: _kBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: _kSubtext,
                      ),
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Título ──
              _SectionLabel(label: 'Título *'),
              const SizedBox(height: 6),
              _StyledField(
                controller: _titleController,
                hint: '¿Qué hay que hacer?',
                icon: Icons.title_rounded,
                autofocus: !_isEditing,
              ),
              const SizedBox(height: 14),

              // ── Descripción ──
              _SectionLabel(label: 'Descripción'),
              const SizedBox(height: 6),
              _StyledField(
                controller: _descController,
                hint: 'Detalles adicionales...',
                icon: Icons.notes_rounded,
                maxLines: 3,
              ),
              const SizedBox(height: 14),

              // ── Prioridad y Estado ──
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionLabel(label: 'Prioridad'),
                        const SizedBox(height: 6),
                        _PrioritySelector(
                          value: _priority,
                          onChanged: (v) => setState(() => _priority = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionLabel(label: 'Estado'),
                        const SizedBox(height: 6),
                        _StatusDropdown(
                          value: _status,
                          onChanged: (v) => setState(() => _status = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Fecha límite ──
              _SectionLabel(label: 'Fecha límite'),
              const SizedBox(height: 6),
              _DatePicker(
                value: _dueDate,
                onChanged: (d) => setState(() => _dueDate = d),
              ),
              const SizedBox(height: 14),

              // ── Categoría ──
              _SectionLabel(label: 'Categoría'),
              const SizedBox(height: 6),
              _CategoryDropdown(
                value: _categoryId,
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              const SizedBox(height: 14),

              // ── Workspace ──
              _SectionLabel(label: 'Equipo (opcional)'),
              const SizedBox(height: 6),
              _WorkspaceDropdown(
                value: _workspaceId,
                onChanged: (v) => setState(() => _workspaceId = v),
              ),
              const SizedBox(height: 24),

              // ── Botones ──
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancelar',
                        style: TextStyle(
                          color: _kSubtext,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              _isEditing ? 'Guardar cambios' : 'Crear tarea',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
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
}

// ── PRIORITY SELECTOR ─────────────────────────────────
class _PrioritySelector extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _PrioritySelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final options = [
      {
        'v': 'A',
        'label': 'Alta',
        'bg': const Color(0xFFFEE2E2),
        'text': const Color(0xFFDC2626),
      },
      {
        'v': 'M',
        'label': 'Media',
        'bg': const Color(0xFFFEF3C7),
        'text': const Color(0xFFD97706),
      },
      {
        'v': 'B',
        'label': 'Baja',
        'bg': const Color(0xFFD1FAE5),
        'text': const Color(0xFF059669),
      },
    ];
    return Row(
      children: options.map((o) {
        final isSelected = value == o['v'];
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(o['v'] as String),
            child: Container(
              margin: const EdgeInsets.only(right: 4),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? (o['bg'] as Color) : _kBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? (o['text'] as Color).withOpacity(0.3)
                      : const Color(0xFFE5E7EB),
                  width: 1.5,
                ),
              ),
              child: Text(
                o['label'] as String,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? (o['text'] as Color) : _kSubtext,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── STATUS DROPDOWN ───────────────────────────────────
class _StatusDropdown extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _StatusDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final options = {
      'TODO': 'Por hacer',
      'IN_PROGRESS': 'En progreso',
      'DONE': 'Completada',
    };
    return Container(
      decoration: BoxDecoration(
        color: _kBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonFormField<String>(
        value: value,
        items: options.entries
            .map(
              (e) => DropdownMenuItem(
                value: e.key,
                child: Text(
                  e.value,
                  style: const TextStyle(fontSize: 13, color: _kText),
                ),
              ),
            )
            .toList(),
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
        style: const TextStyle(fontSize: 13, color: _kText),
        dropdownColor: Colors.white,
        borderRadius: BorderRadius.circular(12),
        isDense: true,
      ),
    );
  }
}

// ── DATE PICKER ───────────────────────────────────────
class _DatePicker extends StatelessWidget {
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  const _DatePicker({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now().add(const Duration(days: 1)),
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365)),
          builder: (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: const ColorScheme.light(
                primary: _kGreen,
                onPrimary: Colors.white,
              ),
            ),
            child: child!,
          ),
        );
        onChanged(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _kBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: value != null
                ? _kGreen.withOpacity(0.3)
                : const Color(0xFFE5E7EB),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: value != null ? _kGreen : const Color(0xFFADB5BD),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                value != null
                    ? '${value!.day}/${value!.month}/${value!.year}'
                    : 'Sin fecha límite',
                style: TextStyle(
                  fontSize: 13,
                  color: value != null ? _kText : const Color(0xFFADB5BD),
                ),
              ),
            ),
            if (value != null)
              GestureDetector(
                onTap: () => onChanged(null),
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: _kSubtext,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── CATEGORY DROPDOWN ─────────────────────────────────
class _CategoryDropdown extends StatelessWidget {
  final int? value;
  final ValueChanged<int?> onChanged;
  const _CategoryDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CategoryCubit, CategoryState>(
      builder: (ctx, state) {
        final categories = state is CategoryLoaded ? state.categories : [];
        return Container(
          decoration: BoxDecoration(
            color: _kBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonFormField<int?>(
            value: value,
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text(
                  'Sin categoría',
                  style: TextStyle(fontSize: 13, color: _kSubtext),
                ),
              ),
              ...categories.map(
                (c) => DropdownMenuItem(
                  value: c.id,
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _parseColor(c.color),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        c.name,
                        style: const TextStyle(fontSize: 13, color: _kText),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            onChanged: onChanged,
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              prefixIcon: Icon(
                Icons.label_outlined,
                size: 16,
                color: Color(0xFFADB5BD),
              ),
            ),
            style: const TextStyle(fontSize: 13, color: _kText),
            dropdownColor: Colors.white,
            borderRadius: BorderRadius.circular(12),
            isDense: true,
          ),
        );
      },
    );
  }

  Color _parseColor(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      final full = clean.length == 6 ? 'FF$clean' : clean;
      return Color(int.parse(full, radix: 16));
    } catch (_) {
      return Colors.grey;
    }
  }
}

// ── WORKSPACE DROPDOWN ────────────────────────────────
class _WorkspaceDropdown extends StatelessWidget {
  final int? value;
  final ValueChanged<int?> onChanged;
  const _WorkspaceDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WorkspaceCubit, WorkspaceState>(
      builder: (ctx, state) {
        final workspaces = state is WorkspaceLoaded ? state.workspaces : [];
        return Container(
          decoration: BoxDecoration(
            color: _kBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonFormField<int?>(
            value: value,
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text(
                  'Personal (sin equipo)',
                  style: TextStyle(fontSize: 13, color: _kSubtext),
                ),
              ),
              ...workspaces.map((w) {
                final id = (w is Map && w['id'] is int) ? w['id'] as int : null;
                final nombre = (w is Map && w['nombre'] != null)
                    ? w['nombre'].toString()
                    : 'Equipo';
                return DropdownMenuItem(
                  value: id,
                  child: Text(
                    nombre,
                    style: const TextStyle(fontSize: 13, color: _kText),
                  ),
                );
              }),
            ],
            onChanged: onChanged,
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              prefixIcon: Icon(
                Icons.groups_outlined,
                size: 16,
                color: Color(0xFFADB5BD),
              ),
            ),
            style: const TextStyle(fontSize: 13, color: _kText),
            dropdownColor: Colors.white,
            borderRadius: BorderRadius.circular(12),
            isDense: true,
          ),
        );
      },
    );
  }
}

// ── SECTION LABEL ─────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: _kSubtext,
        letterSpacing: 0.2,
      ),
    );
  }
}

// ── STYLED FIELD ──────────────────────────────────────
class _StyledField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final int maxLines;
  final bool autofocus;

  const _StyledField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.maxLines = 1,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      autofocus: autofocus,
      style: const TextStyle(fontSize: 14, color: _kText),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFBEC3CB), fontSize: 13),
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
    );
  }
}
