// Clase que representa un examen o prueba asociada a una asignatura
class Test {
  // Identificador único del examen (puede ser nulo antes de guardarse)
  final int? id;

  // Identificador de la asignatura a la que pertenece el examen
  final int subjectId;

  // Título del examen
  final String title;

  // Descripción del examen (opcional)
  final String? description;

  // Fecha de creación del examen (opcional)
  final String? dateCreated;

  // Constructor de la clase Test
  Test({
    this.id,
    required this.subjectId,
    required this.title,
    this.description,
    this.dateCreated,
  });

  // Convierte el objeto Test en un Map
  // Se utiliza para guardar el examen en la base de datos
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subject_id': subjectId,
      'title': title,
      'description': description,
    };
  }

  // Constructor factory que crea un objeto Test
  // a partir de un Map obtenido desde la base de datos
  factory Test.fromMap(Map<String, dynamic> map) {
    return Test(
      id: map['id'] as int?,
      subjectId: map['subject_id'] as int,
      title: map['title'] as String,
      description: map['description'] as String?,
      dateCreated: map['date_created'] as String?,
    );
  }

  // Método copyWith que permite crear una nueva instancia
  // modificando solo los valores necesarios
  Test copyWith({
    int? id,
    int? subjectId,
    String? title,
    String? description,
    String? dateCreated,
  }) {
    return Test(
      id: id ?? this.id,
      subjectId: subjectId ?? this.subjectId,
      title: title ?? this.title,
      description: description ?? this.description,
      dateCreated: dateCreated ?? this.dateCreated,
    );
  }

  // Representación en texto del objeto Test
  // Útil para depuración y registros
  @override
  String toString() {
    return 'Test(id: $id, title: $title, subjectId: $subjectId)';
  }
}
