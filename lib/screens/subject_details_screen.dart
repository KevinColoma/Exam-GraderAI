// Importa los widgets principales de Flutter
import 'package:flutter/material.dart';

// Importa el helper de la base de datos
import 'package:prueba_coloma_kevin/database_helper.dart';

// Importa los modelos necesarios
import 'package:prueba_coloma_kevin/models/student_model.dart';
import 'package:prueba_coloma_kevin/models/subject_model.dart';
import 'package:prueba_coloma_kevin/models/test_model.dart';

// Importa la pantalla de detalle de una prueba
import 'package:prueba_coloma_kevin/screens/test_details_screen.dart';

// Pantalla que muestra el detalle de una materia
class SubjectDetailsScreen extends StatefulWidget {
  // Materia seleccionada
  final Subject subject;

  const SubjectDetailsScreen({super.key, required this.subject});

  @override
  State<SubjectDetailsScreen> createState() => _SubjectDetailsScreenState();
}

// Estado de la pantalla de detalle de la materia
class _SubjectDetailsScreenState extends State<SubjectDetailsScreen>
    with SingleTickerProviderStateMixin {

  // Controlador para manejar las pestañas
  late TabController _tabController;

  // Lista futura de estudiantes inscritos
  late Future<List<Student>> _enrolledStudents;

  // Lista futura de pruebas de la materia
  late Future<List<Test>> _tests;

  @override
  void initState() {
    super.initState();

    // Inicializa el controlador de pestañas (2 pestañas)
    _tabController = TabController(length: 2, vsync: this);

    // Escucha cambios de pestaña para actualizar el botón flotante
    _tabController.addListener(() {
      setState(() {});
    });

    // Carga inicial de datos
    _refreshAllData();
  }

  // Recarga estudiantes y pruebas desde la base de datos
  void _refreshAllData() {
    setState(() {
      _enrolledStudents = DatabaseHelper.instance
          .getStudentsForSubject(widget.subject.id!);
      _tests = DatabaseHelper.instance
          .getTestsForSubject(widget.subject.id!);
    });
  }

  @override
  void dispose() {
    // Libera el controlador de pestañas
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Barra superior con nombre de la materia y pestañas
      appBar: AppBar(
        title: Text(widget.subject.name),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'Estudiantes'),
            Tab(icon: Icon(Icons.assignment), text: 'Pruebas'),
          ],
        ),
      ),

      // Contenido que cambia según la pestaña seleccionada
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStudentsTab(),
          _buildTestsTab(),
        ],
      ),

      // Botón flotante dinámico según la pestaña
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  // Construye el botón flotante dependiendo de la pestaña activa
  Widget? _buildFloatingActionButton() {
    switch (_tabController.index) {
      case 0:
      // Botón para inscribir estudiantes
        return FloatingActionButton(
          onPressed: _showAddStudentDialog,
          tooltip: 'Inscribir Estudiante',
          child: const Icon(Icons.person_add),
        );
      case 1:
      // Botón para crear una nueva prueba
        return FloatingActionButton(
          onPressed: () => _showTestDialog(),
          tooltip: 'Crear Prueba',
          child: const Icon(Icons.note_add),
        );
      default:
        return null;
    }
  }

  // ---------- PESTAÑA DE ESTUDIANTES ----------
  Widget _buildStudentsTab() {
    return FutureBuilder<List<Student>>(
      future: _enrolledStudents,
      builder: (context, snapshot) {
        // Muestra indicador de carga
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());

          // Muestra mensaje si no hay estudiantes
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No hay estudiantes inscritos.'));

          // Muestra la lista de estudiantes inscritos
        } else {
          final students = snapshot.data!;
          return ListView.builder(
            itemCount: students.length,
            itemBuilder: (context, index) {
              final student = students[index];
              return ListTile(
                title: Text(student.name),
                subtitle: Text('ID: ${student.identifier}'),

                // Botón para quitar al estudiante de la materia
                trailing: IconButton(
                  icon: const Icon(Icons.person_remove, color: Colors.red),
                  onPressed: () async {
                    await DatabaseHelper.instance
                        .removeStudentFromSubject(
                      widget.subject.id!,
                      student.id!,
                    );
                    _refreshAllData();
                  },
                ),
              );
            },
          );
        }
      },
    );
  }

  // Diálogo para inscribir estudiantes disponibles
  void _showAddStudentDialog() async {
    final availableStudents = await DatabaseHelper.instance
        .getAvailableStudentsForSubject(widget.subject.id!);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Inscribir Estudiante'),
        content: SizedBox(
          width: double.maxFinite,
          child: availableStudents.isEmpty
              ? const Text('No hay estudiantes disponibles para inscribir.')
              : ListView.builder(
            itemCount: availableStudents.length,
            shrinkWrap: true,
            itemBuilder: (context, index) {
              final student = availableStudents[index];
              return ListTile(
                title: Text(student.name),
                onTap: () async {
                  await DatabaseHelper.instance
                      .addStudentToSubject(
                    widget.subject.id!,
                    student.id!,
                  );
                  _refreshAllData();
                  if (mounted) Navigator.of(context).pop();
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  // ---------- PESTAÑA DE PRUEBAS ----------
  Widget _buildTestsTab() {
    return FutureBuilder<List<Test>>(
      future: _tests,
      builder: (context, snapshot) {
        // Indicador de carga
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());

          // Mensaje si no hay pruebas
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text('No hay pruebas creadas para esta materia.'),
          );

          // Lista de pruebas
        } else {
          final tests = snapshot.data!;
          return ListView.builder(
            itemCount: tests.length,
            itemBuilder: (context, index) {
              final test = tests[index];
              return ListTile(
                title: Text(test.title),
                subtitle: Text(test.description ?? 'Sin descripción'),

                // Navega al detalle de la prueba
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          TestDetailsScreen(test: test),
                    ),
                  ).then((_) => _refreshAllData());
                },

                // Botones para editar o eliminar la prueba
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon:
                      const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () =>
                          _showTestDialog(test: test),
                    ),
                    IconButton(
                      icon:
                      const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        await DatabaseHelper.instance
                            .deleteTest(test.id!);
                        _refreshAllData();
                      },
                    ),
                  ],
                ),
              );
            },
          );
        }
      },
    );
  }

  // Diálogo para crear o editar una prueba
  void _showTestDialog({Test? test}) async {
    final formKey = GlobalKey<FormState>();
    final titleController =
    TextEditingController(text: test?.title ?? '');
    final descriptionController =
    TextEditingController(text: test?.description ?? '');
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
                decoration: const InputDecoration(
                    labelText: 'Título de la prueba'),
                validator: (value) =>
                value!.isEmpty ? 'Este campo es obligatorio' : null,
              ),
              TextFormField(
                controller: descriptionController,
                decoration: const InputDecoration(
                    labelText: 'Descripción (Opcional)'),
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
}
