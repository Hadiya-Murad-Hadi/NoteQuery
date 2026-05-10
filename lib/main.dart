import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'theme/colors.dart';
import 'screens/dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );
  runApp(const NoteQueryApp());
}

class NoteQueryApp extends StatelessWidget {
  const NoteQueryApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NoteQuery',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: NQColors.bg,
        colorScheme: const ColorScheme.dark(
          primary: NQColors.accent,
          surface: NQColors.surface,
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}