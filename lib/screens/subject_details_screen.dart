import 'package:flutter/material.dart';
import 'package:prueba_coloma_kevin/database_helper.dart';
import 'package:prueba_coloma_kevin/models/student_model.dart';
import 'package:prueba_coloma_kevin/models/subject_model.dart';
import 'package:prueba_coloma_kevin/models/test_model.dart';
import 'package:prueba_coloma_kevin/screens/test_details_screen.dart';

class SubjectDetailsScreen extends StatefulWidget {
  final Subject subject;

  const SubjectDetailsScreen({super.key, required this.subject});

  @override
  State<SubjectDetailsScreen> createState() => _SubjectDetailsScreenState();
}

class _SubjectDetailsScreenState extends State<SubjectDetailsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<Student>> _enrolledStudents;
  late Future<List<Test>> _tests;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _refreshAllData();
  }

  void _refreshAllData() {
    setState(() {
      _enrolledStudents = DatabaseHelper.instance.getStudentsForSubject(widget.subject.id!);
      _tests = DatabaseHelper.instance.getTestsForSubject(widget.subject.id!);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.subject.name),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.people_alt_outlined), text: 'Estudiantes'),
            Tab(icon: Icon(Icons.assignment_outlined), text: 'Pruebas'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStudentsTab(),
          _buildTestsTab(),
        ],
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  Widget? _buildFloatingActionButton() {
    switch (_tabController.index) {
      case 0:
        return FloatingActionButton.extended(
          onPressed: _showAddStudentDialog,
          label: const Text('Inscribir Estudiante'),
          icon: const Icon(Icons.person_add_alt_1),
        );
      case 1:
        return FloatingActionButton.extended(
          onPressed: () => _showTestDialog(),
          label: const Text('Crear Prueba'),
          icon: const Icon(Icons.note_add_outlined),
        );
      default:
        return null;
    }
  }

  Widget _buildStudentsTab() {
    return FutureBuilder<List<Student>>(
      future: _enrolledStudents,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyState(
            icon: Icons.school_outlined,
            title: 'No hay estudiantes inscritos',
            message: 'Usa el botón "Inscribir Estudiante" para añadir alumnos a esta materia.',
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
                  trailing: IconButton(
                    icon: const Icon(Icons.person_remove_outlined),
                    tooltip: 'Quitar de la materia',
                    onPressed: () async {
                      await DatabaseHelper.instance.removeStudentFromSubject(widget.subject.id!, student.id!);
                      _refreshAllData();
                    },
                  ),
                ),
              );
            },
          );
        }
      },
    );
  }

  void _showAddStudentDialog() async {
    final availableStudents = await DatabaseHelper.instance.getAvailableStudentsForSubject(widget.subject.id!);
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Inscribir Estudiante'),
        content: SizedBox(
          width: double.maxFinite,
          child: availableStudents.isEmpty
              ? const Text('Todos tus estudiantes ya están inscritos en esta materia.')
              : ListView.builder(
                  itemCount: availableStudents.length,
                  shrinkWrap: true,
                  itemBuilder: (context, index) {
                    final student = availableStudents[index];
                    return ListTile(
                      title: Text(student.name),
                      onTap: () async {
                        await DatabaseHelper.instance.addStudentToSubject(widget.subject.id!, student.id!);
                        _refreshAllData();
                        if (mounted) Navigator.of(context).pop();
                      },
                    );
                  },
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cerrar'))],
      ),
    );
  }

  Widget _buildTestsTab() {
    return FutureBuilder<List<Test>>(
      future: _tests,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'No hay pruebas creadas',
            message: 'Usa el botón "Crear Prueba" para añadir el primer examen a esta materia.',
          );
        } else {
          final tests = snapshot.data!;
          return ListView.builder(
            itemCount: tests.length,
            itemBuilder: (context, index) {
              final test = tests[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.assignment_turned_in_outlined),
                  title: Text(test.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(test.description ?? 'Pulsa para añadir preguntas y calificar'),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => TestDetailsScreen(test: test))).then((_) => _refreshAllData()),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _showTestDialog(test: test)),
                      IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async {
                        await DatabaseHelper.instance.deleteTest(test.id!);
                        _refreshAllData();
                      }),
                    ],
                  ),
                ),
              );
            },
          );
        }
      },
    );
  }

  void _showTestDialog({Test? test}) async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: test?.title ?? '');
    final descriptionController = TextEditingController(text: test?.description ?? '');
    final isEditing = test != null;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEditing ? 'Editar Prueba' : 'Crear Prueba'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Título de la prueba'),
                validator: (value) => value!.isEmpty ? 'Este campo es obligatorio' : null,
              ),
              TextFormField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Descripción (Opcional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final newTest = Test(
                  id: test?.id,
                  subjectId: widget.subject.id!,
                  title: titleController.text,
                  description: descriptionController.text,
                );
                if (isEditing) {
                  await DatabaseHelper.instance.updateTest(newTest);
                } else {
                  await DatabaseHelper.instance.insertTest(newTest);
                }
                if (!mounted) return;
                _refreshAllData();
                Navigator.of(context).pop();
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({required IconData icon, required String title, required String message}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 80, color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
            const SizedBox(height: 24),
            Text(title, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
