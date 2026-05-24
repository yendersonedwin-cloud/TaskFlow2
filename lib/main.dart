import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/date_symbol_data_local.dart'; // ← FIX: importar esto

import 'data/api_provider.dart';
import 'bloc/task/task_cubit.dart';
import 'bloc/category/category_cubit.dart';
import 'bloc/auth/auth_cubit.dart';
import 'bloc/workspace/workspace_cubit.dart';

import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';

// ── Paleta global de la app ─────────────────────────
const kGreen = Color(0xFF10B981);
const kGreenDark = Color(0xFF059669);
const kGreenLight = Color(0xFFD1FAE5);
const kBg = Color(0xFFF0F4F8);
const kText = Color(0xFF111827);
const kSubtext = Color(0xFF6B7280);

// ── Entry point ──────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es', null); // ← FIX: inicializar locale español
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        context.read<AuthCubit>().tryAutoLogin();
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(create: (context) => ApiProvider()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => AuthCubit(context.read<ApiProvider>()),
            lazy: false,
          ),
          BlocProvider(
            create: (context) => CategoryCubit(context.read<ApiProvider>()),
            lazy: false,
          ),
          BlocProvider(
            create: (context) => WorkspaceCubit(context.read<ApiProvider>()),
            lazy: false,
          ),
          BlocProvider(
            create: (context) => TaskCubit(context.read<ApiProvider>()),
            lazy: true,
          ),
        ],
        child: MaterialApp(
          title: 'TaskFlow',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: const Color(0xFF10B981),
            scaffoldBackgroundColor: kBg,
            fontFamily: 'Roboto',
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: kText,
              elevation: 0,
              surfaceTintColor: Colors.white,
              titleTextStyle: TextStyle(
                color: kText,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
              iconTheme: IconThemeData(color: Color(0xFF374151)),
            ),
            cardTheme: CardThemeData(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          initialRoute: '/login',
          routes: {
            '/login': (context) => const LoginScreen(),
            '/register': (context) => const RegisterScreen(),
            '/dashboard': (context) => const DashboardScreen(),
          },
        ),
      ),
    );
  }
}