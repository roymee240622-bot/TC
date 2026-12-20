import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'providers/app_provider.dart';
import 'screens/home_shell.dart';
import 'screens/setup_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppProvider()..init(),
      child: const MoneySheetApp(),
    ),
  );
}

class MoneySheetApp extends StatelessWidget {
  const MoneySheetApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<AppProvider, ThemeMode>((p) => p.themeMode);

    return MaterialApp(
      title: 'บันทึกรายรับ-รายจ่าย',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const _AppGate(),
    );
  }
}

class _AppGate extends StatelessWidget {
  const _AppGate();

  @override
  Widget build(BuildContext context) {
    final initialized = context.select<AppProvider, bool>((p) => p.initialized);
    final isReady = context.select<AppProvider, bool>((p) => p.isReady);

    if (!initialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return isReady ? const HomeShell() : const SetupScreen();
  }
}
