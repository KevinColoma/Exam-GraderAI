import 'package:flutter/material.dart';
import 'package:prueba_coloma_kevin/database_helper.dart';
import 'package:prueba_coloma_kevin/models/subject_model.dart';
import 'package:prueba_coloma_kevin/screens/subject_details_screen.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  late Future<List<Subject>> _subjectList;

  @override
  void initState() {
    super.initState();
    _refreshSubjectList();
  }

  void _refreshSubjectList() {
    setState(() {
      _subjectList = DatabaseHelper.instance.getAllSubjects();
    });
  }

  void _showSubjectDialog({Subject? subject}) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: subject?.name ?? '');
    final teacherController = TextEditingController(text: subject?.teacherName ?? '');
    final isEditing = subject != null;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isEditing ? 'Editar Materia' : 'Añadir Materia'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nombre de la materia'),
                  validator: (value) => value!.isEmpty ? 'Este campo es obligatorio' : null,
                ),
                TextFormField(
                  controller: teacherController,
                  decoration: const InputDecoration(labelText: 'Nombre del docente'),
                  validator: (value) => value!.isEmpty ? 'Este campo es obligatorio' : null,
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
                  final newSubject = Subject(
                    id: subject?.id,
                    name: nameController.text,
                    teacherName: teacherController.text,
                  );

                  if (isEditing) {
                    await DatabaseHelper.instance.updateSubject(newSubject);
                  } else {
                    await DatabaseHelper.instance.insertSubject(newSubject);
                  }
                  
                  if (!mounted) return;
                  _refreshSubjectList();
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
        title: const Text('Gestión de Materias'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aquí puedes crear, ver y organizar tus materias. Pulsa en una para añadir pruebas y estudiantes.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7)),
            ),
            const SizedBox(height: 16),
            const Divider(),
            Expanded(
              child: FutureBuilder<List<Subject>>(
                future: _subjectList,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text('Error al cargar las materias: ${snapshot.error}'));
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'No tienes ninguna materia creada todavía.\n\n¡Comienza pulsando el botón azul (+) para añadir tu primera materia!',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    );
                  } else {
                    final subjects = snapshot.data!;
                    return ListView.builder(
                      itemCount: subjects.length,
                      itemBuilder: (context, index) {
                        final subject = subjects[index];
                        return Card(
                          child: ListTile(
                            title: Text(subject.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(subject.teacherName),
                            leading: const Icon(Icons.book_outlined),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(icon: const Icon(Icons.edit), onPressed: () => _showSubjectDialog(subject: subject)),
                                IconButton(icon: const Icon(Icons.delete), onPressed: () async {
                                  await DatabaseHelper.instance.deleteSubject(subject.id!);
                                  _refreshSubjectList();
                                }),
                              ],
                            ),
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => SubjectDetailsScreen(subject: subject))).then((_) => _refreshSubjectList()),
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
        onPressed: () => _showSubjectDialog(),
        tooltip: 'Añadir Nueva Materia',
        child: const Icon(Icons.add),
      ),
    );
  }
}
