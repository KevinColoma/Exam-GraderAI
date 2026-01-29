// Importa funcionalidades para trabajar con archivos del sistema
import 'dart:io';

// Permite seleccionar archivos desde el dispositivo
import 'package:file_picker/file_picker.dart';

// Widgets principales de Flutter
import 'package:flutter/material.dart';

// Permite tomar fotos con la cámara
import 'package:image_picker/image_picker.dart';

// Permite obtener rutas del sistema (documentos, cache, etc.)
import 'package:path_provider/path_provider.dart';

// Permite mostrar e imprimir documentos PDF
import 'package:printing/printing.dart';

// Acceso a la base de datos
import 'package:prueba_coloma_kevin/database_helper.dart';

// Generador de PDFs para pruebas
import 'package:prueba_coloma_kevin/generators/pdf_generator.dart';

// Modelos de datos
import 'package:prueba_coloma_kevin/models/question_model.dart';
import 'package:prueba_coloma_kevin/models/result_detail_model.dart';
import 'package:prueba_coloma_kevin/models/result_model.dart';
import 'package:prueba_coloma_kevin/models/student_model.dart';
import 'package:prueba_coloma_kevin/models/test_model.dart';

// Parser para archivos en formato Aiken
import 'package:prueba_coloma_kevin/parsers/aiken_parser.dart';

// Servicio de inteligencia artificial para escanear respuestas
import 'package:prueba_coloma_kevin/services/ai_service.dart';

// Utilidades para manejo de rutas
import 'package:path/path.dart' as p;

// Pantalla de detalle de una prueba
class TestDetailsScreen extends StatefulWidget {
  final Test test;

  const TestDetailsScreen({super.key, required this.test});

  @override
  State<TestDetailsScreen> createState() => _TestDetailsScreenState();
}

// Estado de la pantalla de detalle de la prueba
class _TestDetailsScreenState extends State<TestDetailsScreen> {

  // Lista futura de preguntas asociadas a la prueba
  late Future<List<Question>> _questions;

  // Parser de archivos Aiken
  final AikenParser _parser = AikenParser();

  // Servicio de IA para leer respuestas desde imágenes
  final AIService _aiService = AIService();

  // Indica si el proceso de calificación está en curso
  bool _isGrading = false;

  @override
  void initState() {
    super.initState();
    // Carga inicial de las preguntas
    _refreshQuestions();
  }

  // Actualiza la lista de preguntas desde la base de datos
  void _refreshQuestions() {
    setState(() {
      _questions =
          DatabaseHelper.instance.getQuestionsForTest(widget.test.id!);
    });
  }

  // ---------------- FUNCIONES PRINCIPALES ----------------

  // Importa preguntas desde un archivo de texto en formato Aiken
  Future<void> _importFile() async {

    // Abre el selector de archivos
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt'],
    );

    if (result == null || result.files.single.path == null) return;

    // Lee el contenido del archivo
    final file = File(result.files.single.path!);
    final content = await file.readAsString();

    // Parsea las preguntas
    final List<Question> parsedQuestions =
    _parser.parse(content, widget.test.id!);

    // Inserta cada pregunta en la base de datos
    for (final question in parsedQuestions) {
      await DatabaseHelper.instance.insertQuestion(question);
    }

    if (!mounted) return;

    // Actualiza la lista y muestra mensaje
    _refreshQuestions();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
        Text('${parsedQuestions.length} preguntas importadas.'),
      ),
    );
  }

  // Genera un PDF con la prueba
  Future<void> _generatePdf() async {
    final questions = await _questions;

    // Verifica que existan preguntas
    if (questions.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay preguntas para generar un PDF.'),
        ),
      );
      return;
    }

    // Genera el PDF y lo muestra
    final pdfBytes =
    await PdfGenerator.generateTestPdf(widget.test, questions);
    await Printing.layoutPdf(
      onLayout: (format) async => pdfBytes,
    );
  }

  // Inicia el flujo completo de calificación
  Future<void> _startGradingFlow() async {

    // Obtiene los estudiantes inscritos en la materia
    final students = await DatabaseHelper.instance
        .getStudentsForSubject(widget.test.subjectId);

    if (students.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
          Text('No hay estudiantes inscritos en esta materia.'),
        ),
      );
      return;
    }

    // Selecciona el estudiante
    final selectedStudent =
    await _showStudentSelectionDialog(students);
    if (selectedStudent == null) return;

    final questions = await _questions;
    if (questions.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Esta prueba no tiene preguntas.'),
        ),
      );
      return;
    }

    // Toma la foto y califica
    await _takePictureAndGrade(selectedStudent, questions);
  }

  // Toma una foto del examen y realiza la calificación
  Future<void> _takePictureAndGrade(
      Student student, List<Question> questions) async {

    final imagePicker = ImagePicker();
    final pickedFile =
    await imagePicker.pickImage(source: ImageSource.camera);

    if (pickedFile == null) return;

    setState(() => _isGrading = true);

    try {
      final imageFile = File(pickedFile.path);

      // Escanea respuestas usando IA
      final scannedAnswers =
      await _aiService.scanAnswers(imageFile);

      // Calcula la nota y guarda los resultados
      final double finalScore =
      await _calculateAndSaveResults(
          student, questions, scannedAnswers, imageFile);

      if (!mounted) return;

      // Muestra la nota final
      await _showFinalScoreDialog(student.name, finalScore);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al calificar: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isGrading = false);
      }
    }
  }

  // Calcula la nota y guarda resultados y detalle en la base de datos
  Future<double> _calculateAndSaveResults(
      Student student,
      List<Question> questions,
      Map<String, String> scannedAnswers,
      File image,
      ) async {

    double totalScore = 0;
    List<ResultDetail> details = [];

    // Recorre cada pregunta
    for (int i = 0; i < questions.length; i++) {
      final question = questions[i];
      final questionNumber = (i + 1).toString();

      final studentAnswer =
      scannedAnswers[questionNumber]?.toUpperCase();

      final isCorrect =
          studentAnswer == question.correctAnswer?.toUpperCase();

      final points = isCorrect ? question.weight : 0.0;
      totalScore += points;

      details.add(
        ResultDetail(
          resultId: 0, // ID temporal
          questionId: question.id!,
          studentAnswer: studentAnswer,
          isCorrect: isCorrect,
          pointsEarned: points,
        ),
      );
    }

    // Guarda la imagen escaneada como respaldo
    final directory = await getApplicationDocumentsDirectory();
    final imagePath = p.join(
      directory.path,
      'scan_${widget.test.id}_${student.id}_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await image.copy(imagePath);

    // Crea el resultado final
    final result = Result(
      testId: widget.test.id!,
      studentId: student.id!,
      totalScore: totalScore,
      backupImagePath: imagePath,
    );

    // Inserta todo en una transacción
    await DatabaseHelper.instance.insertResult(result, details);

    return totalScore;
  }

  // ---------------- DIÁLOGOS ----------------

  // Diálogo para seleccionar un estudiante
  Future<Student?> _showStudentSelectionDialog(
      List<Student> students) {
    return showDialog<Student>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Para quién es la prueba?'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            itemCount: students.length,
            shrinkWrap: true,
            itemBuilder: (context, index) {
              final student = students[index];
              return ListTile(
                title: Text(student.name),
                onTap: () =>
                    Navigator.of(context).pop(student),
              );
            },
          ),
        ),
      ),
    );
  }

  // Diálogo para mostrar la nota final
  Future<void> _showFinalScoreDialog(
      String studentName, double score) {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Calificación Completada'),
        content: Text(
            'La nota de $studentName es: ${score.toStringAsFixed(2)}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // ---------------- CONSTRUCCIÓN DE LA UI ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.test.title),
        actions: [
          // Botón para generar PDF
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: _generatePdf,
            tooltip: 'Generar PDF',
          ),
          // Botón para calificar examen
          IconButton(
            icon: const Icon(Icons.camera_alt),
            onPressed: _startGradingFlow,
            tooltip: 'Calificar Examen',
          ),
        ],
      ),

      body: Stack(
        children: [

          // Lista de preguntas
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: FutureBuilder<List<Question>>(
              future: _questions,
              builder: (context, snapshot) {

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(
                      child: Text('Error: ${snapshot.error}'));
                } else if (!snapshot.hasData ||
                    snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text(
                      'No hay preguntas. Presiona + para importarlas.',
                      textAlign: TextAlign.center,
                    ),
                  );
                } else {
                  final questions = snapshot.data!;
                  return ListView.builder(
                    itemCount: questions.length,
                    itemBuilder: (context, index) {
                      final question = questions[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            vertical: 8, horizontal: 4),
                        child: Padding(
                          padding:
                          const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${index + 1}. ${question.questionText}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium,
                              ),
                              const SizedBox(height: 8),
                              ...question.options.map(
                                    (opt) => Text(
                                    '  ${opt.optionLabel}) ${opt.optionText}'),
                              ),
                              const SizedBox(height: 8),
                              Chip(
                                label: Text(
                                  'Respuesta: ${question.correctAnswer}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall,
                                ),
                              ),
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.end,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                        Icons.edit,
                                        color: Colors.blue),
                                    onPressed: () {},
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red),
                                    onPressed: () async {
                                      await DatabaseHelper
                                          .instance
                                          .deleteQuestion(
                                          question.id!);
                                      _refreshQuestions();
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }
              },
            ),
          ),

          // Pantalla de carga durante la calificación
          if (_isGrading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      'Calificando con IA...',
                      style: TextStyle(
                          color: Colors.white, fontSize: 18),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),

      // Botón para importar preguntas
      floatingActionButton: FloatingActionButton(
        onPressed: _importFile,
        tooltip: 'Importar Preguntas',
        child: const Icon(Icons.upload_file),
      ),
    );
  }
}
