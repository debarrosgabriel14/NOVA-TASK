import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

import 'features/mobile_gate.dart';

import 'core/focus_controller.dart';
import 'core/nova_store.dart';
import 'core/web_platform.dart'
    if (dart.library.js_interop) 'core/web_platform_browser.dart';
import 'desktop/desktop_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    runApp(const MobileGate());
    return;
  }
  final store = NovaStore(repository: platformRepository());
  await store.initialize();
  if (kIsWeb) unawaited(store.sync.connectWeb(webUsername()));
  onWebLock(() async {
    store.sync.disconnect();
    await store.flush();
    if (store.storageError != null) throw StateError(store.storageError!);
  });
  runApp(NovaApp(store: store, focus: FocusController(store)));
}

class NovaApp extends StatelessWidget {
  const NovaApp({
    super.key,
    required this.store,
    required this.focus,
    this.onLock,
    this.username,
    this.lockLabel = 'Bloquear',
    this.accountNotice = '',
  });
  final NovaStore store;
  final FocusController focus;
  final VoidCallback? onLock;
  final String? username;
  final String lockLabel;
  final String accountNotice;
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
    home: username == null
        ? DesktopShell(store: store, focus: focus)
        : Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  if (accountNotice.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(accountNotice),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'NOVA · $username',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: onLock,
                          icon: const Icon(Icons.lock_outline, size: 16),
                          label: Text(lockLabel),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: DesktopShell(store: store, focus: focus),
                  ),
                ],
              ),
            ),
          ),
  );
}
