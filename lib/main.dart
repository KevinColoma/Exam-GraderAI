import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:prueba_coloma_kevin/database_helper.dart';
import 'package:prueba_coloma_kevin/generators/excel_generator.dart';
import 'package:prueba_coloma_kevin/screens/students_screen.dart';
import 'package:prueba_coloma_kevin/screens/subjects_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const Color vsCodeBackground = Color(0xFF1E1E1E);
    const Color vsCodeSurface = Color(0xFF252526);
    const Color vsCodeAccent = Color(0xFF007ACC);
    const Color vsCodeText = Color(0xFFD4D4D4);

    return MaterialApp(
      title: 'Exam Grader',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: vsCodeBackground,
        colorScheme: const ColorScheme.dark(
          primary: vsCodeAccent,
          secondary: vsCodeAccent,
          surface: vsCodeSurface,
          onSurface: vsCodeText,
          background: vsCodeBackground,
          onBackground: vsCodeText,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: vsCodeSurface,
          elevation: 4,
          titleTextStyle: TextStyle(color: vsCodeText, fontSize: 20, fontWeight: FontWeight.w500),
          iconTheme: IconThemeData(color: vsCodeText),
        ),
        cardTheme: const CardThemeData(
          color: vsCodeSurface,
          elevation: 2,
          margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: vsCodeAccent,
          foregroundColor: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: vsCodeAccent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: vsCodeText),
          bodyMedium: TextStyle(color: vsCodeText),
          headlineSmall: TextStyle(color: vsCodeText, fontWeight: FontWeight.bold),
          titleLarge: TextStyle(color: vsCodeText, fontWeight: FontWeight.bold),
          titleMedium: TextStyle(color: vsCodeText, fontStyle: FontStyle.italic),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          labelStyle: TextStyle(color: vsCodeText),
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: vsCodeAccent, width: 2.0),
          ),
        ),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: vsCodeAccent,
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFF444444),
          space: 1,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Exam Grader - Calificador IA'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Panel de Control',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _MenuCard(
              icon: Icons.book,
              title: 'Gestionar Materias y Pruebas',
              subtitle: 'Crea materias, inscribe alumnos y prepara exámenes.',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SubjectsScreen())),
            ),
            const SizedBox(height: 16),
            _MenuCard(
              icon: Icons.people,
              title: 'Gestionar Estudiantes',
              subtitle: 'Añade, edita o elimina los estudiantes de tu institución.',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const StudentsScreen())),
            ),
            const Spacer(), // Pushes the export button to the bottom
            const Divider(),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.download),
              label: const Text('Exportar Todos los Resultados'),
              onPressed: () => _exportResultsToExcel(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.surface, // Use surface color for secondary action
                foregroundColor: Theme.of(context).colorScheme.onSurface, // Use text color
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportResultsToExcel(BuildContext context) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    try {
      final resultsData = await DatabaseHelper.instance.getResultsForExcel();
      if (resultsData.isEmpty) {
        scaffoldMessenger.showSnackBar(const SnackBar(content: Text('No hay resultados para exportar.')));
        return;
      }

      final excelBytes = await ExcelGenerator.generateResultsExcel(resultsData);
      if (excelBytes == null) {
        scaffoldMessenger.showSnackBar(const SnackBar(content: Text('Error al generar el archivo Excel.')));
        return;
      }

      await Printing.sharePdf(
          bytes: Uint8List.fromList(excelBytes),
          filename: 'resultados_examenes_${DateTime.now().millisecondsSinceEpoch}.xlsx');

    } catch (e) {
      scaffoldMessenger.showSnackBar(SnackBar(content: Text('Error al exportar: $e')));
    }
  }
}

// Custom widget for the menu cards on the home page
class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuCard({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias, // Ensures the InkWell ripple stays within the card borders
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(icon, size: 40, color: theme.colorScheme.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleLarge?.copyWith(fontSize: 18)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: theme.textTheme.bodyMedium?.copyWith(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7))),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
            ],
          ),
        ),
      ),
    );
  }
}
