import 'package:material_ui/material_ui.dart';

import 'app_shell.dart';
import 'app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
