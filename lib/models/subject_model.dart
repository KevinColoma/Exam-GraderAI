// Clase que representa una asignatura o materia
class Subject {
  // Identificador único de la asignatura (puede ser nulo antes de guardarse)
  final int? id;

  // Nombre de la asignatura
  final String name;

  // Nombre del docente a cargo de la asignatura
  final String teacherName;

  // Nombre de la institución a la que pertenece la asignatura (opcional)
  final String? institution;

  // Fecha de creación del registro (opcional)
  final String? createdAt;

  // Constructor constante de la clase Subject
  const Subject({
    this.id,
    required this.name,
    required this.teacherName,
    this.institution,
    this.createdAt,
  });

  // Convierte el objeto Subject en un Map
  // Las claves deben coincidir con los nombres de las columnas de la base de datos
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'teacher_name': teacherName,
      'institution': institution,
    };
  }

  // Constructor factory que crea un objeto Subject
  // a partir de un Map obtenido desde la base de datos
  factory Subject.fromMap(Map<String, dynamic> map) {
    return Subject(
      id: map['id'] as int?,
      name: map['name'] as String,
      teacherName: map['teacher_name'] as String,
      institution: map['institution'] as String?,
      createdAt: map['created_at'] as String?,
    );
  }

  // Método copyWith que permite crear una nueva instancia
  // modificando solo los valores necesarios
  Subject copyWith({
    int? id,
    String? name,
    String? teacherName,
    String? institution,
    String? createdAt,
  }) {
    return Subject(
      id: id ?? this.id,
      name: name ?? this.name,
      teacherName: teacherName ?? this.teacherName,
      institution: institution ?? this.institution,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // Representación en texto del objeto Subject
  // Útil para depuración y registros
  @override
  String toString() {
    return 'Subject(id: $id, name: $name, teacherName: $teacherName)';
  }
}
