import 'package:flutter/material.dart';
import 'package:prueba_coloma_kevin/database_helper.dart';
import 'package:prueba_coloma_kevin/models/student_model.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  late Future<List<Student>> _studentList;

  @override
  void initState() {
    super.initState();
    _refreshStudentList();
  }

  void _refreshStudentList() {
    setState(() {
      _studentList = DatabaseHelper.instance.getAllStudents();
    });
  }

  void _showStudentDialog({Student? student}) async {
    final formKey = GlobalKey<FormState>();
    final identifierController = TextEditingController(text: student?.identifier ?? '');
    final nameController = TextEditingController(text: student?.name ?? '');
    final emailController = TextEditingController(text: student?.email ?? '');
    final isEditing = student != null;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isEditing ? 'Editar Estudiante' : 'Añadir Estudiante'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: identifierController,
                  decoration: const InputDecoration(labelText: 'Cédula o ID'),
                  validator: (value) => value!.isEmpty ? 'Este campo es obligatorio' : null,
                ),
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nombre completo'),
                  validator: (value) => value!.isEmpty ? 'Este campo es obligatorio' : null,
                ),
                TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(labelText: 'Email (Opcional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final newStudent = Student(
                    id: student?.id,
                    identifier: identifierController.text,
                    name: nameController.text,
                    email: emailController.text,
                  );

                  if (isEditing) {
                    await DatabaseHelper.instance.updateStudent(newStudent);
                  } else {
                    await DatabaseHelper.instance.insertStudent(newStudent);
                  }

                  if (!mounted) return;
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
      appBar: AppBar(
        title: const Text('Gestión de Estudiantes'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Administra el registro de todos tus estudiantes. Estos estudiantes podrán ser inscritos en tus materias.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7)),
            ),
            const SizedBox(height: 16),
            const Divider(),
            Expanded(
              child: FutureBuilder<List<Student>>(
                future: _studentList,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text('Error al cargar los estudiantes: ${snapshot.error}'));
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Aún no has registrado ningún estudiante.\n\nUtiliza el botón azul (+) para añadir al primer miembro de tu lista.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    );
                  } else {
                    final students = snapshot.data!;
                    return ListView.builder(
                      itemCount: students.length,
                      itemBuilder: (context, index) {
                        final student = students[index];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.person_outline),
                            title: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('ID: ${student.identifier}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(icon: const Icon(Icons.edit), onPressed: () => _showStudentDialog(student: student)),
                                IconButton(icon: const Icon(Icons.delete), onPressed: () async {
                                  await DatabaseHelper.instance.deleteStudent(student.id!);
                                  _refreshStudentList();
                                }),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showStudentDialog(),
        tooltip: 'Añadir Nuevo Estudiante',
        child: const Icon(Icons.add),
      ),
    );
  }
}
