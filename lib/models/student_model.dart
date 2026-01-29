// Clase que representa a un estudiante
class Student {
  // Identificador único del estudiante (puede ser nulo antes de guardarse)
  final int? id;

  // Identificador personal del estudiante (cédula o ID institucional)
  final String identifier;

  // Nombre completo del estudiante
  final String name;

  // Correo electrónico del estudiante (opcional)
  final String? email;

  // Constructor constante de la clase Student
  const Student({
    this.id,
    required this.identifier,
    required this.name,
    this.email,
  });

  // Convierte el objeto Student en un Map
  // Se utiliza para guardar el estudiante en la base de datos
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'identifier': identifier,
      'name': name,
      'email': email,
    };
  }

  // Constructor factory que crea un objeto Student
  // a partir de un Map obtenido desde la base de datos
  factory Student.fromMap(Map<String, dynamic> map) {
    return Student(
      id: map['id'] as int?,
      identifier: map['identifier'] as String,
      name: map['name'] as String,
      email: map['email'] as String?,
    );
  }

  // Método copyWith que permite crear una nueva instancia
  // modificando solo los valores necesarios
  Student copyWith({
    int? id,
    String? identifier,
    String? name,
    String? email,
  }) {
    return Student(
      id: id ?? this.id,
      identifier: identifier ?? this.identifier,
      name: name ?? this.name,
      email: email ?? this.email,
    );
  }

  // Representación en texto del objeto Student
  // Útil para depuración y registros
  @override
  String toString() {
    return 'Student(id: $id, name: $name, identifier: $identifier)';
  }
}
