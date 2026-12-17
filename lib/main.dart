import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'providers/app_state.dart';
import 'screens/main_shell.dart';
import 'screens/splash_screen.dart';
import 'services/backend_service.dart';
import 'services/firebase_backend_service.dart';
import 'services/local_backend_service.dart';

/// Aktifkan dengan `--dart-define=USE_FIREBASE=true` setelah konfigurasi
/// `flutterfire configure` dan `google-services.json`.
const bool kUseFirebase = bool.fromEnvironment(
  'USE_FIREBASE',
  defaultValue: false,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  BackendService backend;
  if (kUseFirebase) {
    try {
      await Firebase.initializeApp();
      backend = FirebaseBackendService();
    } catch (_) {
      backend = LocalBackendService();
    }
  } else {
    backend = LocalBackendService();
  }

  final appState = AppState(backend);
  await appState.initialize();

  runApp(KampusEventApp(appState: appState));
}

class KampusEventApp extends StatelessWidget {
  final AppState appState;
  final bool skipSplash;

  const KampusEventApp({
    super.key,
    required this.appState,
    this.skipSplash = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: MaterialApp(
        title: 'KampusEvent',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: skipSplash ? const MainShell() : const SplashScreen(),
      ),
    );
  }
}
