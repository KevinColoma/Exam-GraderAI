// Importa el modelo de opciones de respuesta
import 'package:prueba_coloma_kevin/models/option_model.dart';

// Importa el modelo de preguntas
import 'package:prueba_coloma_kevin/models/question_model.dart';

// Clase encargada de interpretar archivos en formato Aiken
class AikenParser {

  // Método que procesa el contenido de un archivo Aiken
  // y devuelve una lista de preguntas asociadas a un test
  List<Question> parse(String content, int testId) {
    // Lista donde se almacenarán las preguntas creadas
    final List<Question> questions = [];

    // Divide el contenido del archivo en bloques de preguntas
    // usando líneas vacías como separador
    final questionBlocks = content.trim().split(RegExp(r'\n\s*\n'));

    // Recorre cada bloque de pregunta
    for (final block in questionBlocks) {
      // Divide el bloque en líneas individuales
      final lines = block.trim().split('\n');

      // Si el bloque no tiene líneas, se omite
      if (lines.isEmpty) continue;

      // La primera línea corresponde al texto de la pregunta
      final questionText = lines.first.trim();

      // Lista de opciones de respuesta
      final options = <Option>[];

      // Variable para almacenar la respuesta correcta
      String? answer;

      // Procesa el resto de las líneas para obtener opciones y respuesta
      for (int i = 1; i < lines.length; i++) {
        final line = lines[i].trim();

        // Si la línea comienza con "ANSWER:", se obtiene la respuesta correcta
        if (line.startsWith('ANSWER:')) {
          answer = line.substring('ANSWER:'.length).trim();

          // Si la línea coincide con el formato de opción (A., B), C), etc.)
        } else if (RegExp(r'^[A-Z][.)]').hasMatch(line)) {
          options.add(
            Option(
              // Identificador temporal de la pregunta
              // Se asignará correctamente al guardarse en la base de datos
              questionId: 0,

              // Letra de la opción (A, B, C, etc.)
              optionLabel: line.substring(0, 1),

              // Texto de la opción sin la letra ni el separador
              optionText: line.substring(2).trim(),
            ),
          );
        }
      }

      // Verifica que la pregunta tenga texto, opciones y respuesta correcta
      if (questionText.isNotEmpty && options.isNotEmpty && answer != null) {
        questions.add(
          Question(
            testId: testId,
            questionText: questionText,
            questionType: QuestionType.multiple,
            options: options,
            correctAnswer: answer,
          ),
        );
      }
    }

    // Retorna la lista de preguntas procesadas
    return questions;
  }
}
