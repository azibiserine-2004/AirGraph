import 'package:flutter/material.dart';

import 'app_shell.dart';
import 'app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorWidget.builder = (details) => Material(
        color: const Color(0xFFF7F9FC),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.error_outline,
                        color: Color(0xFFB42318), size: 38),
                    SizedBox(height: 12),
                    Text(
                      'AirGraph a rencontré une erreur',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Votre graphe reste disponible dans l’application. '
                      'Revenez à l’écran précédent puis réessayez.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
  runApp(const AirGraphApp());
}

class AirGraphApp extends StatelessWidget {
  const AirGraphApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'AirGraph',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const AppShell(),
      );
}
