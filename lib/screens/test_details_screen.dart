import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:prueba_coloma_kevin/database_helper.dart';
import 'package:prueba_coloma_kevin/generators/pdf_generator.dart';
import 'package:prueba_coloma_kevin/models/question_model.dart';
import 'package:prueba_coloma_kevin/models/result_detail_model.dart';
import 'package:prueba_coloma_kevin/models/result_model.dart';
import 'package:prueba_coloma_kevin/models/student_model.dart';
import 'package:prueba_coloma_kevin/models/test_model.dart';
import 'package:prueba_coloma_kevin/parsers/aiken_parser.dart';
import 'package:prueba_coloma_kevin/services/ai_service.dart';
import 'package:path/path.dart' as p;

class TestDetailsScreen extends StatefulWidget {
  final Test test;

  const TestDetailsScreen({super.key, required this.test});

  @override
  State<TestDetailsScreen> createState() => _TestDetailsScreenState();
}

class _TestDetailsScreenState extends State<TestDetailsScreen> {
  late Future<List<Question>> _questions;
  final AikenParser _parser = AikenParser();
  final AIService _aiService = AIService();
  bool _isGrading = false;

  @override
  void initState() {
    super.initState();
    _refreshQuestions();
  }

  void _refreshQuestions() {
    setState(() {
      _questions = DatabaseHelper.instance.getQuestionsForTest(widget.test.id!);
    });
  }

  Future<void> _importFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['txt']);
    if (result == null || result.files.single.path == null) return;

    final file = File(result.files.single.path!);
    final content = await file.readAsString();
    final List<Question> parsedQuestions = _parser.parse(content, widget.test.id!);

    for (final question in parsedQuestions) {
      await DatabaseHelper.instance.insertQuestion(question);
    }

    if (!mounted) return;
    _refreshQuestions();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${parsedQuestions.length} preguntas importadas.')));
  }

  Future<void> _generatePdf() async {
    final questions = await _questions;
    if (questions.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No hay preguntas para generar un PDF.')));
      return;
    }
    final pdfBytes = await PdfGenerator.generateTestPdf(widget.test, questions);
    await Printing.layoutPdf(onLayout: (format) async => pdfBytes);
  }

  Future<void> _startGradingFlow() async {
    final students = await DatabaseHelper.instance.getStudentsForSubject(widget.test.subjectId);
    if (students.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No hay estudiantes inscritos en esta materia.')));
      return;
    }

    final selectedStudent = await _showStudentSelectionDialog(students);
    if (selectedStudent == null) return;

    final questions = await _questions;
    if (questions.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Esta prueba no tiene preguntas.')));
      return;
    }

    await _takePictureAndGrade(selectedStudent, questions);
  }

  Future<void> _takePictureAndGrade(Student student, List<Question> questions) async {
    final imagePicker = ImagePicker();
    final pickedFile = await imagePicker.pickImage(source: ImageSource.camera);
    if (pickedFile == null) return;

    setState(() => _isGrading = true);

    try {
      final imageFile = File(pickedFile.path);
      final scannedAnswers = await _aiService.scanAnswers(imageFile);
      final double finalScore = await _calculateAndSaveResults(student, questions, scannedAnswers, imageFile);

      if (!mounted) return;
      await _showFinalScoreDialog(student.name, finalScore);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al calificar: $e')));
    } finally {
      if (mounted) {
        setState(() => _isGrading = false);
      }
    }
  }
  
  Future<double> _calculateAndSaveResults(Student student, List<Question> questions, Map<String, String> scannedAnswers, File image) async {
    double totalScore = 0;
    List<ResultDetail> details = [];

    for (int i = 0; i < questions.length; i++) {
      final question = questions[i];
      final questionNumber = (i + 1).toString();
      final studentAnswer = scannedAnswers[questionNumber]?.toUpperCase();
      final isCorrect = studentAnswer == question.correctAnswer?.toUpperCase();
      final points = isCorrect ? question.weight : 0.0;
      totalScore += points;

      details.add(ResultDetail(
        resultId: 0,
        questionId: question.id!,
        studentAnswer: studentAnswer,
        isCorrect: isCorrect,
        pointsEarned: points,
      ));
    }

    final directory = await getApplicationDocumentsDirectory();
    final imagePath = p.join(directory.path, 'scan_${widget.test.id}_${student.id}_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await image.copy(imagePath);

    final result = Result(
      testId: widget.test.id!,
      studentId: student.id!,
      totalScore: totalScore,
      backupImagePath: imagePath,
    );

    await DatabaseHelper.instance.insertResult(result, details);
    return totalScore;
  }

  Future<void> _showQuestionDialog(Question question) async {
    final formKey = GlobalKey<FormState>();
    final questionTextController = TextEditingController(text: question.questionText);
    final correctAnswerController = TextEditingController(text: question.correctAnswer);
    final weightController = TextEditingController(text: question.weight.toString());

    return showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Editar Pregunta'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: questionTextController,
                    decoration: const InputDecoration(labelText: 'Texto de la pregunta'),
                    maxLines: 3,
                    validator: (value) => value!.isEmpty ? 'El texto no puede estar vacío' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: correctAnswerController,
                    decoration: const InputDecoration(labelText: 'Respuesta Correcta (ej: A, B, V, F)'),
                    validator: (value) => value!.isEmpty ? 'La respuesta no puede estar vacía' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: weightController,
                    decoration: const InputDecoration(labelText: 'Puntuación (valor)'),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'La puntuación no puede estar vacía';
                      if (double.tryParse(value) == null) return 'Debe ser un número válido';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final updatedQuestion = Question(
                    id: question.id,
                    testId: question.testId,
                    questionText: questionTextController.text,
                    correctAnswer: correctAnswerController.text.toUpperCase(),
                    weight: double.parse(weightController.text),
                    questionType: question.questionType, // Mantener el tipo y opciones originales
                    options: question.options,
                  );

                  await DatabaseHelper.instance.updateQuestion(updatedQuestion);
                  if (!mounted) return;
                  _refreshQuestions();
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Guardar Cambios'),
            ),
          ],
        );
      },
    );
  }

  Future<Student?> _showStudentSelectionDialog(List<Student> students) {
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
              return ListTile(title: Text(student.name), onTap: () => Navigator.of(context).pop(student));
            },
          ),
        ),
      ),
    );
  }

   Future<void> _showFinalScoreDialog(String studentName, double score) {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Calificación Completada'),
        content: Text('La nota de $studentName es: ${score.toStringAsFixed(2)}'),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.test.title),
        actions: [
          IconButton(icon: const Icon(Icons.picture_as_pdf_outlined), onPressed: _generatePdf, tooltip: 'Generar PDF'),
          IconButton(icon: const Icon(Icons.camera_alt_outlined), onPressed: _startGradingFlow, tooltip: 'Calificar Examen'),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildInfoPanel(),
              const Divider(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: FutureBuilder<List<Question>>(
                    future: _questions,
                    builder: (context, snapshot) {
                       if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        } else if (snapshot.hasError) {
                          return Center(child: Text('Error: ${snapshot.error}'));
                        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                          return _buildEmptyState();
                        } else {
                        final questions = snapshot.data!;
                        return ListView.builder(
                          itemCount: questions.length,
                          itemBuilder: (context, index) {
                            final question = questions[index];
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${index + 1}. ${question.questionText}', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16)),
                                    const SizedBox(height: 8),
                                    ...question.options.map((opt) => Text('  ${opt.optionLabel}) ${opt.optionText}')),
                                    const SizedBox(height: 8),
                                    Chip(label: Text('Respuesta: ${question.correctAnswer}')),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _showQuestionDialog(question)),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline),
                                          onPressed: () async {
                                            await DatabaseHelper.instance.deleteQuestion(question.id!);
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
              ),
            ],
          ),
          if (_isGrading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                   mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Calificando con IA...', style: TextStyle(color: Colors.white, fontSize: 18)),
                  ],
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _importFile,
        label: const Text('Importar Preguntas'),
        icon: const Icon(Icons.upload_file_outlined),
      ),
    );
  }

  Widget _buildInfoPanel() {
    return Container(
      color: Theme.of(context).colorScheme.surface.withOpacity(0.5),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: const Row(
        children: [
          Icon(Icons.info_outline, size: 28),
          SizedBox(width: 16),
          Expanded(
            child: Text(
              'Importa preguntas desde un archivo Aiken (.txt), genera un PDF para imprimir o califica un examen usando la cámara.',
              style: TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.file_copy_outlined, size: 80, color: Colors.white54),
            const SizedBox(height: 24),
            Text('Esta prueba está vacía', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              'Pulsa el botón "Importar Preguntas" para cargar las preguntas desde un archivo de texto con formato Aiken.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
