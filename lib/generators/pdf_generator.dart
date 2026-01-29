// Importación para manejar datos binarios (bytes) del PDF generado
import 'dart:typed_data';

// Importación de constantes y formatos del PDF
import 'package:pdf/pdf.dart';

// Importación de widgets para construir el contenido del PDF
import 'package:pdf/widgets.dart' as pw;

// Modelos de datos de la aplicación
import 'package:prueba_coloma_kevin/models/question_model.dart';
import 'package:prueba_coloma_kevin/models/test_model.dart';

/// Clase encargada de generar archivos PDF para las pruebas
class PdfGenerator {

  /// Genera un archivo PDF a partir de una prueba y su lista de preguntas
  /// Retorna el documento en formato Uint8List para su descarga o visualización
  static Future<Uint8List> generateTestPdf(
      Test test,
      List<Question> questions) async {

    // Creación del documento PDF
    final pdf = pw.Document();

    // ------------------ PÁGINA 1: Examen ------------------
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            _buildHeader(test),          // Encabezado del examen
            pw.SizedBox(height: 20),
            _buildQuestions(questions),  // Listado de preguntas
          ];
        },
      ),
    );

    // ------------------ PÁGINA 2: Hoja de Respuestas ------------------
    // Página separada optimizada para el escaneo por IA
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return _buildAnswerSheet(test, questions);
        },
      ),
    );

    // Retorna el documento PDF generado en bytes
    return pdf.save();
  }

  /// Construye el encabezado del examen
  /// Incluye título, descripción y espacio para el nombre del estudiante
  static pw.Widget _buildHeader(Test test) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          test.title,
          style: pw.TextStyle(
            fontSize: 24,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          test.description ?? '',
          style: pw.TextStyle(
            fontSize: 16,
            fontStyle: pw.FontStyle.italic,
          ),
        ),
        pw.Divider(height: 20),
        pw.Text(
          'Nombre del estudiante: __________________________________________',
        ),
        pw.SizedBox(height: 10),
      ],
    );
  }

  /// Construye el listado de preguntas del examen
  /// Muestra el texto de la pregunta y sus opciones si es de selección múltiple
  static pw.Widget _buildQuestions(List<Question> questions) {
    return pw.ListView.builder(
      itemCount: questions.length,
      itemBuilder: (context, index) {
        final question = questions[index];

        return pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 15),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Texto principal de la pregunta
              pw.Text(
                '${index + 1}. ${question.questionText}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 8),

              // Opciones solo si la pregunta es de selección múltiple
              if (question.questionType == QuestionType.multiple)
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: question.options.map((opt) {
                    return pw.Container(
                      padding: const pw.EdgeInsets.only(
                        left: 15,
                        top: 4,
                        bottom: 4,
                      ),
                      child: pw.Text(
                        '${opt.optionLabel}) ${opt.optionText}',
                      ),
                    );
                  }).toList(),
                ),

              pw.SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  /// Construye la hoja de respuestas
  /// Diseñada para facilitar el reconocimiento automático por IA
  static pw.Widget _buildAnswerSheet(
      Test test,
      List<Question> questions) {

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Título de la hoja de respuestas
        pw.Header(
          level: 0,
          child: pw.Text('Hoja de Respuestas - ${test.title}'),
        ),

        pw.Text(
          'Nombre del estudiante: __________________________________________',
        ),
        pw.SizedBox(height: 20),

        // Cuadrícula de respuestas
        pw.GridView(
          crossAxisCount: 5,      // Número de columnas
          childAspectRatio: 2.5,  // Proporción de cada celda
          children: List.generate(questions.length, (index) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '${index + 1}.',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.Container(
                  height: 20,
                  width: 50,
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(
                      color: PdfColors.black,
                      width: 1,
                    ),
                  ),
                ),
              ],
            );
          }),
        ),

        pw.SizedBox(height: 40),

        // Pie de página
        pw.Footer(
          title: pw.Text('Fin de la prueba'),
        ),
      ],
    );
  }
}
