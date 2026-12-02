import 'package:material_ui/material_ui.dart';

import 'core/focus_controller.dart';
import 'core/nova_store.dart';
import 'core/web_platform.dart'
    if (dart.library.js_interop) 'core/web_platform_browser.dart';
import 'desktop/desktop_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = NovaStore(repository: platformRepository());
  await store.initialize();
  onWebLock(() async {
    await store.flush();
    if (store.storageError != null) throw StateError(store.storageError!);
  });
  runApp(NovaApp(store: store, focus: FocusController(store)));
}

class NovaApp extends StatelessWidget {
  const NovaApp({super.key, required this.store, required this.focus});
  final NovaStore store;
  final FocusController focus;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'NOVA Task',
    debugShowCheckedModeBanner: false,
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF5069E8),
        surface: Colors.white,
        primary: const Color(0xFF5069E8),
      ),
      scaffoldBackgroundColor: const Color(0xFFF4F6FA),
      fontFamily: 'Roboto',
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: Color(0xFF263852), fontSize: 14),
        bodySmall: TextStyle(color: Color(0xFF718096), fontSize: 12),
        titleLarge: TextStyle(
          color: Color(0xFF172B4D),
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF6F7FB),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE8ECF2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF5069E8)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFEBEEF4),
        thickness: 1,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: const Color(0xFF738198)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      tooltipTheme: const TooltipThemeData(
        waitDuration: Duration(milliseconds: 500),
      ),
    ),
    home: DesktopShell(store: store, focus: focus),
  );
}
