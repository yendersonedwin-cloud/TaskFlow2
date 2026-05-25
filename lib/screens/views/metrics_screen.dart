import 'package:flutter/material.dart';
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

class MetricsScreen extends StatefulWidget {
  final int workspaceId;
  const MetricsScreen({super.key, required this.workspaceId});

  @override
  State<MetricsScreen> createState() => _MetricsScreenState();
}

class _MetricsScreenState extends State<MetricsScreen> {
  Map<String, dynamic> _metrics = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMetrics();
  }

  Future<void> _loadMetrics() async {
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthSuccess) {
      setState(() {
        _error = 'No autenticado';
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final metrics = await context.read<WorkspaceCubit>().getWorkspaceMetrics(widget.workspaceId, authState.token);
      if (metrics.isEmpty) {
        setState(() {
          _error = 'No se recibieron datos del servidor';
          _loading = false;
        });
      } else {
        setState(() {
          _metrics = metrics;
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _kGreen));
    }
    if (_error != null) {
      return _buildError();
    }
    return RefreshIndicator(
      onRefresh: _loadMetrics,
      color: _kGreen,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildGlobalMetrics(),
            const SizedBox(height: 16),
            _buildMemberProgress(),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Color(0xFFEF4444)),
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(fontSize: 13, color: _kSubtext), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadMetrics,
            style: ElevatedButton.styleFrom(
              backgroundColor: _kGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  Widget _buildGlobalMetrics() {
    final totalTareas = _metrics['total_tareas'] ?? 0;
    final totalCompletadas = _metrics['total_completadas'] ?? 0;
    final progresoGlobal = _metrics['progreso_global'] ?? 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '📊 Estadísticas generales',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kText),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildStatCard('Total tareas', totalTareas.toString(), const Color(0xFF3B82F6)),
              const SizedBox(width: 12),
              _buildStatCard('Completadas', totalCompletadas.toString(), _kGreen),
              const SizedBox(width: 12),
              _buildStatCard('Progreso', '$progresoGlobal%', const Color(0xFF8B5CF6)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color, height: 1),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberProgress() {
    final productividad = _metrics['productividad_grupal'] ?? [];
    if (productividad is! List || productividad.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
        ),
        child: const Center(
          child: Text(
            'No hay tareas asignadas a miembros',
            style: TextStyle(fontSize: 14, color: _kSubtext),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '👥 Progreso por miembro',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kText),
          ),
          const SizedBox(height: 16),
          ...productividad.map<Widget>((member) => _buildMemberRow(member)).toList(),
        ],
      ),
    );
  }

  Widget _buildMemberRow(Map<String, dynamic> member) {
    final username = member['username'] ?? 'Usuario';
    final total = member['total'] ?? 0;
    final completadas = member['completadas'] ?? 0;
    final progreso = member['progreso'] ?? 0;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _kGreenLight,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    username.isNotEmpty ? username[0].toUpperCase() : '?',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _kGreenDark),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  username,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kText),
                ),
              ),
              Text(
                '$completadas / $total',
                style: const TextStyle(fontSize: 12, color: _kSubtext),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progreso / 100,
              backgroundColor: const Color(0xFFF3F4F6),
              valueColor: const AlwaysStoppedAnimation<Color>(_kGreen),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${progreso.toStringAsFixed(0)}% completado',
            style: const TextStyle(fontSize: 11, color: _kSubtext),
          ),
        ],
      ),
    );
  }
}