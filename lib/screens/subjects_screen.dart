// Importa los widgets principales de Flutter
import 'package:flutter/material.dart';

// Importa el helper para acceder a la base de datos
import 'package:prueba_coloma_kevin/database_helper.dart';

// Importa el modelo de Materia
import 'package:prueba_coloma_kevin/models/subject_model.dart';

// Importa la pantalla de detalle de una materia
import 'package:prueba_coloma_kevin/screens/subject_details_screen.dart';

// Pantalla principal para gestionar las materias
class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

// Estado de la pantalla de materias
class _SubjectsScreenState extends State<SubjectsScreen> {

  // Lista futura de materias obtenidas desde la base de datos
  late Future<List<Subject>> _subjectList;

  @override
  void initState() {
    super.initState();
    // Carga inicial de la lista de materias
    _refreshSubjectList();
  }

  // Actualiza la lista de materias desde la base de datos
  void _refreshSubjectList() {
    setState(() {
      _subjectList = DatabaseHelper.instance.getAllSubjects();
    });
  }

  // Muestra un diálogo para crear o editar una materia
  void _showSubjectDialog({Subject? subject}) async {

    // Llave para validar el formulario
    final formKey = GlobalKey<FormState>();

    // Controladores de texto para los campos del formulario
    final nameController =
    TextEditingController(text: subject?.name ?? '');
    final teacherController =
    TextEditingController(text: subject?.teacherName ?? '');

    // Indica si se está editando una materia existente
    final isEditing = subject != null;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          // Título dinámico según la acción
          title: Text(isEditing ? 'Editar Materia' : 'Añadir Materia'),

          // Contenido del diálogo con formulario
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                // Campo para el nombre de la materia
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                      labelText: 'Nombre de la materia'),
                  validator: (value) =>
                  value!.isEmpty ? 'Este campo es obligatorio' : null,
                ),

                // Campo para el nombre del docente
                TextFormField(
                  controller: teacherController,
                  decoration: const InputDecoration(
                      labelText: 'Nombre del docente'),
                  validator: (value) =>
                  value!.isEmpty ? 'Este campo es obligatorio' : null,
                ),
              ],
            ),
          ),

          // Botones del diálogo
          actions: [
            // Botón para cerrar el diálogo sin guardar
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),

            // Botón para guardar la materia
            ElevatedButton(
              onPressed: () async {
                // Valida el formulario
                if (formKey.currentState!.validate()) {

                  // Crea el objeto Materia
                  final newSubject = Subject(
                    id: subject?.id, // Mantiene el ID si se edita
                    name: nameController.text,
                    teacherName: teacherController.text,
                  );

                  // Inserta o actualiza según corresponda
                  if (isEditing) {
                    await DatabaseHelper.instance
                        .updateSubject(newSubject);
                  } else {
                    await DatabaseHelper.instance
                        .insertSubject(newSubject);
                  }

                  // Verifica que el widget siga montado
                  if (!mounted) return;

                  // Actualiza la lista y cierra el diálogo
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

      // Barra superior de la pantalla
      appBar: AppBar(
        title: const Text('Gestionar Materias'),
      ),

      // Cuerpo principal que depende de datos futuros
      body: FutureBuilder<List<Subject>>(
        future: _subjectList,
        builder: (context, snapshot) {

          // Muestra un indicador de carga
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());

            // Muestra mensaje de error
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));

            // Muestra mensaje si no hay materias
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'No hay materias registradas.\n'
                    'Presiona el botón + para añadir una.',
                textAlign: TextAlign.center,
              ),
            );

            // Muestra la lista de materias
          } else {
            final subjects = snapshot.data!;
            return ListView.builder(
              itemCount: subjects.length,
              itemBuilder: (context, index) {
                final subject = subjects[index];
                return ListTile(
                  title: Text(subject.name),
                  subtitle: Text(subject.teacherName),

                  // Navega al detalle de la materia
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            SubjectDetailsScreen(subject: subject),
                      ),
                    ).then((_) => _refreshSubjectList());
                  },

                  // Botones para editar y eliminar
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit,
                            color: Colors.blue),
                        onPressed: () =>
                            _showSubjectDialog(subject: subject),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete,
                            color: Colors.red),
                        onPressed: () async {
                          await DatabaseHelper.instance
                              .deleteSubject(subject.id!);
                          _refreshSubjectList();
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

      // Botón flotante para añadir una nueva materia
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showSubjectDialog(),
        tooltip: 'Añadir Materia',
        child: const Icon(Icons.add),
      ),
    );
  }
}
