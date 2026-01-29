// Clase que representa el detalle del resultado de una pregunta respondida
class ResultDetail {
  // Identificador único del detalle del resultado (puede ser nulo antes de guardarse)
  final int? id;

  // Identificador del resultado general al que pertenece este detalle
  final int resultId;

  // Identificador de la pregunta evaluada
  final int questionId;

  // Respuesta del estudiante
  // Es el valor leído (por ejemplo desde una imagen) como 'A', 'B', etc.
  final String? studentAnswer;

  // Indica si la respuesta es correcta o no
  final bool isCorrect;

  // Puntaje obtenido por esta pregunta
  final double pointsEarned;

  // Constructor de la clase ResultDetail
  ResultDetail({
    this.id,
    required this.resultId,
    required this.questionId,
    this.studentAnswer,
    required this.isCorrect,
    required this.pointsEarned,
  });

  // Convierte el objeto ResultDetail en un Map
  // Se utiliza para guardar la información en la base de datos
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'result_id': resultId,
      'question_id': questionId,
      'student_answer': studentAnswer,
      // El valor booleano se guarda como entero (1 = verdadero, 0 = falso)
      'is_correct': isCorrect ? 1 : 0,
      'points_earned': pointsEarned,
    };
  }

  // Constructor factory que crea un objeto ResultDetail
  // a partir de un Map obtenido desde la base de datos
  factory ResultDetail.fromMap(Map<String, dynamic> map) {
    return ResultDetail(
      id: map['id'] as int?,
      resultId: map['result_id'] as int,
      questionId: map['question_id'] as int,
      studentAnswer: map['student_answer'] as String?,
      // Convierte el entero almacenado en la base de datos a booleano
      isCorrect: (map['is_correct'] as int) == 1,
      // Asegura que el puntaje sea de tipo double
      pointsEarned: (map['points_earned'] as num).toDouble(),
    );
  }
}
