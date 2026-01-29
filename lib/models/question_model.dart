// Importa el modelo Option, que representa las opciones de una pregunta
import 'package:prueba_coloma_kevin/models/option_model.dart';

// Enumeración que define los tipos de preguntas soportados
// multiple: opción múltiple
// trueFalse: verdadero o falso
// open: pregunta abierta
enum QuestionType { multiple, trueFalse, open }

// Clase que representa una pregunta dentro de un test o examen
class Question {
  // Identificador único de la pregunta (puede ser nulo si aún no se guarda en la base de datos)
  final int? id;

  // Identificador del test al que pertenece la pregunta
  final int testId;

  // Texto de la pregunta
  final String questionText;

  // Tipo de la pregunta (opción múltiple, verdadero/falso o abierta)
  final QuestionType questionType;

  // Respuesta correcta:
  // Puede ser 'A', 'B', 'V', 'F' o texto libre para preguntas abiertas
  final String? correctAnswer;

  // Peso de la pregunta para el cálculo de la nota
  final double weight;

  // Lista de opciones para preguntas de opción múltiple
  List<Option> options;

  // Constructor de la clase Question
  Question({
    this.id,
    required this.testId,
    required this.questionText,
    required this.questionType,
    this.correctAnswer,
    this.weight = 1.0, // Valor por defecto del peso
    this.options = const [], // Lista vacía por defecto
  });

  // Convierte el objeto Question en un Map
  // Este método se usa para operaciones con la base de datos
  // No incluye las opciones, ya que suelen guardarse en otra tabla
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'test_id': testId,
      'question_text': questionText,
      // Convierte el enum a String eliminando el nombre de la clase
      'question_type': questionType.toString().split('.').last,
      'correct_answer': correctAnswer,
      'weight': weight,
    };
  }

  // Constructor de tipo factory que crea un objeto Question
  // a partir de un Map obtenido desde la base de datos
  factory Question.fromMap(Map<String, dynamic> map) {
    return Question(
      id: map['id'] as int?,
      testId: map['test_id'] as int,
      questionText: map['question_text'] as String,
      // Convierte el String guardado en la base de datos
      // nuevamente al enum QuestionType
      questionType: QuestionType.values.firstWhere(
            (e) => e.toString().split('.').last == map['question_type'],
        // Si no coincide ningún valor, se usa pregunta abierta por defecto
        orElse: () => QuestionType.open,
      ),
      correctAnswer: map['correct_answer'] as String?,
      // Se asegura de convertir el peso a double
      weight: (map['weight'] as num).toDouble(),
    );
  }
}
