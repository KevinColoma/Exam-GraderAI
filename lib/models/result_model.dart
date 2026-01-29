// Clase que representa el resultado general de un examen o test
class Result {
  // Identificador único del resultado (puede ser nulo antes de guardarse)
  final int? id;

  // Identificador del test evaluado
  final int testId;

  // Identificador del estudiante que rindió el test
  final int studentId;

  // Puntaje total obtenido en el test
  final double totalScore;

  // Ruta local de la imagen escaneada como respaldo
  final String backupImagePath;

  // Fecha en la que se realizó el escaneo (puede ser nula)
  final String? scanDate;

  // Constructor de la clase Result
  Result({
    this.id,
    required this.testId,
    required this.studentId,
    required this.totalScore,
    required this.backupImagePath,
    this.scanDate,
  });

  // Convierte el objeto Result en un Map
  // Se utiliza para guardar el resultado en la base de datos
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'test_id': testId,
      'student_id': studentId,
      'total_score': totalScore,
      'backup_image_path': backupImagePath,
    };
  }

  // Constructor factory que crea un objeto Result
  // a partir de un Map obtenido desde la base de datos
  factory Result.fromMap(Map<String, dynamic> map) {
    return Result(
      id: map['id'] as int?,
      testId: map['test_id'] as int,
      studentId: map['student_id'] as int,
      // Convierte el puntaje total a tipo double
      totalScore: (map['total_score'] as num).toDouble(),
      backupImagePath: map['backup_image_path'] as String,
      scanDate: map['scan_date'] as String?,
    );
  }
}
