import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:prueba_coloma_kevin/models/question_model.dart';
import 'package:prueba_coloma_kevin/models/test_model.dart';

class PdfGenerator {
  static Future<Uint8List> generateTestPdf(Test test, List<Question> questions) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        header: (context) => _buildHeader(test),
        build: (context) => [_buildQuestions(questions)],
      ),
    );

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => _buildAnswerSheet(test, questions),
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildHeader(Test test) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(test.title, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Text(test.description ?? '', style: pw.TextStyle(fontSize: 14, fontStyle: pw.FontStyle.italic)),
        pw.SizedBox(height: 12),
        pw.Text('Nombre del estudiante: __________________________________________'),
        pw.SizedBox(height: 5),
        pw.Divider(),
        pw.SizedBox(height: 10),
      ],
    );
  }

  static pw.Widget _buildQuestions(List<Question> questions) {
    return pw.ListView.builder(
      itemCount: questions.length,
      itemBuilder: (context, index) {
        final question = questions[index];
        return pw.Container(
          margin: pw.EdgeInsets.only(bottom: 20),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('${index + 1}. ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                  pw.Expanded(child: pw.Text(question.questionText, style: pw.TextStyle(fontSize: 12))),
                ],
              ),
              pw.SizedBox(height: 10),
              if (question.questionType == QuestionType.multiple)
                pw.Padding(
                  padding: pw.EdgeInsets.only(left: 15),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: question.options.map((opt) {
                      return pw.Padding(
                        padding: pw.EdgeInsets.symmetric(vertical: 2),
                        child: pw.Text('${opt.optionLabel}) ${opt.optionText}', style: pw.TextStyle(fontSize: 11)),
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  static pw.Widget _buildAnswerSheet(Test test, List<Question> questions) {
    const double circleDiameter = 10;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Header(level: 0, text: 'Hoja de Respuestas - ${test.title}'),
        pw.Text('Nombre: _________________________________________   Fecha: ______________'),
        pw.SizedBox(height: 15),
        pw.Text(
          'Instrucciones: Rellene completamente el círculo que corresponde a la respuesta correcta.',
          style: pw.TextStyle(fontSize: 10, fontStyle: pw.FontStyle.italic)
        ),
        pw.SizedBox(height: 15),
        pw.ListView.separated(
          itemCount: questions.length,
          separatorBuilder: (context, index) => pw.Divider(height: 15),
          itemBuilder: (context, index) {
            final question = questions[index];
            return pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.SizedBox(
                  width: 30,
                  child: pw.Text('${index + 1}.', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                ),
                ...question.options.map((opt) {
                  return pw.Row(
                    children: [
                      pw.Container(
                        width: circleDiameter,
                        height: circleDiameter,
                        margin: pw.EdgeInsets.symmetric(horizontal: 8),
                        decoration: pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          border: pw.Border.all(color: PdfColors.black, width: 1),
                        ),
                      ),
                      pw.Text(opt.optionLabel, style: pw.TextStyle(fontSize: 12)),
                      pw.SizedBox(width: 15),
                    ],
                  );
                }).toList(),
              ],
            );
          },
        ),
        pw.Spacer(),
        pw.Footer(title: pw.Text('Fin de la prueba')),
      ],
    );
  }
}