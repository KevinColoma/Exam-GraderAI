// Importa los widgets principales de Flutter
import 'package:flutter/material.dart';

// Importa el helper de la base de datos
import 'package:prueba_coloma_kevin/database_helper.dart';

// Importa el modelo de estudiante
import 'package:prueba_coloma_kevin/models/student_model.dart';

// Pantalla principal para la gestión de estudiantes
class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

// Estado de la pantalla de estudiantes
class _StudentsScreenState extends State<StudentsScreen> {
  // Variable que contendrá la lista de estudiantes obtenida de la base de datos
  late Future<List<Student>> _studentList;

  @override
  void initState() {
    super.initState();
    // Carga inicial de estudiantes
    _refreshStudentList();
  }

  // Método para recargar la lista de estudiantes desde la base de datos
  void _refreshStudentList() {
    setState(() {
      _studentList = DatabaseHelper.instance.getAllStudents();
    });
  }

  // Muestra un diálogo para agregar o editar un estudiante
  void _showStudentDialog({Student? student}) async {
    // Llave del formulario para validación
    final formKey = GlobalKey<FormState>();

    // Controladores de texto para los campos del formulario
    final identifierController =
    TextEditingController(text: student?.identifier ?? '');
    final nameController =
    TextEditingController(text: student?.name ?? '');
    final emailController =
    TextEditingController(text: student?.email ?? '');

    // Determina si se está editando o creando un nuevo estudiante
    final isEditing = student != null;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          // Título dinámico según la acción
          title: Text(isEditing ? 'Editar Estudiante' : 'Añadir Estudiante'),

          // Contenido del diálogo con formulario
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Campo para la cédula o identificador
                TextFormField(
                  controller: identifierController,
                  decoration:
                  const InputDecoration(labelText: 'Cédula o ID'),
                  validator: (value) =>
                  value!.isEmpty ? 'Este campo es obligatorio' : null,
                ),

                // Campo para el nombre completo
                TextFormField(
                  controller: nameController,
                  decoration:
                  const InputDecoration(labelText: 'Nombre completo'),
                  validator: (value) =>
                  value!.isEmpty ? 'Este campo es obligatorio' : null,
                ),

                // Campo para el correo electrónico (opcional)
                TextFormField(
                  controller: emailController,
                  decoration:
                  const InputDecoration(labelText: 'Email (Opcional)'),
                ),
              ],
            ),
          ),

          // Botones de acción del diálogo
          actions: [
            // Botón para cancelar y cerrar el diálogo
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),

            // Botón para guardar el estudiante
            ElevatedButton(
              onPressed: () async {
                // Valida el formulario antes de continuar
                if (formKey.currentState!.validate()) {
                  // Crea el objeto Student con los datos ingresados
                  final newStudent = Student(
                    id: student?.id,
                    identifier: identifierController.text,
                    name: nameController.text,
                    email: emailController.text,
                  );

                  // Decide si se inserta o se actualiza el estudiante
                  if (isEditing) {
                    await DatabaseHelper.instance
                        .updateStudent(newStudent);
                  } else {
                    await DatabaseHelper.instance
                        .insertStudent(newStudent);
                  }

                  // Verifica que el widget siga montado
                  if (!mounted) return;

                  // Actualiza la lista y cierra el diálogo
                  _refreshStudentList();
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Barra superior de la pantalla
      appBar: AppBar(
        title: const Text('Gestionar Estudiantes'),
      ),

      // Cuerpo principal que depende de datos asincrónicos
      body: FutureBuilder<List<Student>>(
        future: _studentList,
        builder: (context, snapshot) {
          // Muestra un indicador de carga mientras se obtienen los datos
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());

            // Muestra un mensaje de error si ocurre un problema
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));

            // Muestra un mensaje si no hay estudiantes registrados
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'No hay estudiantes registrados.\n'
                    'Presiona el botón + para añadir uno.',
                textAlign: TextAlign.center,
              ),
            );

            // Muestra la lista de estudiantes
          } else {
            final students = snapshot.data!;
            return ListView.builder(
              itemCount: students.length,
              itemBuilder: (context, index) {
                final student = students[index];

                return ListTile(
                  // Nombre del estudiante
                  title: Text(student.name),

                  // Identificador del estudiante
                  subtitle: Text('ID: ${student.identifier}'),

                  // Botones de acciones (editar y eliminar)
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Botón para editar el estudiante
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () =>
                            _showStudentDialog(student: student),
                      ),

                      // Botón para eliminar el estudiante
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          await DatabaseHelper.instance
                              .deleteStudent(student.id!);
                          _refreshStudentList();
                        },
                      ),
                    ],
                  ),
                );
              },
            );
          }
        },
      ),

      // Botón flotante para añadir un nuevo estudiante
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showStudentDialog(),
        tooltip: 'Añadir Estudiante',
        child: const Icon(Icons.add),
      ),
    );
  }
}
