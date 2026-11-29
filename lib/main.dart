import 'package:material_ui/material_ui.dart';
import 'home_screen.dart';
import "new_plan_screen.dart";

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: Colors.lightBlue);
    return MaterialApp(
      title: 'Restaurant Name',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        appBarTheme: AppBarTheme(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
        ),
      ),
      home: const NewPlanScreen(),
    );
  }
}