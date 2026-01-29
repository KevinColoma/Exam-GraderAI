import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:prueba_coloma_kevin/models/option_model.dart';
import 'package:prueba_coloma_kevin/models/question_model.dart';
import 'package:prueba_coloma_kevin/models/result_detail_model.dart';
import 'package:prueba_coloma_kevin/models/result_model.dart';
import 'package:prueba_coloma_kevin/models/student_model.dart';
import 'package:prueba_coloma_kevin/models/subject_model.dart';
import 'package:prueba_coloma_kevin/models/test_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('exam_grader.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
      onConfigure: _onConfigure, // Importante para activar Foreign Keys
    );
  }

  Future<void> _onConfigure(Database db) async {
    // Activa las llaves foráneas para mantener la integridad referencial
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _createDB(Database db, int version) async {
    // 1. Tabla de MATERIAS
    await db.execute('''
      CREATE TABLE subjects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        teacher_name TEXT NOT NULL,
        institution TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 2. Tabla de ESTUDIANTES
    await db.execute('''
      CREATE TABLE students (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        identifier TEXT NOT NULL UNIQUE, -- Cédula o ID estudiantil
        name TEXT NOT NULL,
        email TEXT
      )
    ''');

    // 3. Tabla Pivote: MATERIA_ESTUDIANTE (Relación N:M)
    await db.execute('''
      CREATE TABLE subject_students (
        subject_id INTEGER NOT NULL,
        student_id INTEGER NOT NULL,
        PRIMARY KEY (subject_id, student_id),
        FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE
      )
    ''');

    // 4. Tabla de PRUEBAS (El examen en sí)
    await db.execute('''
      CREATE TABLE tests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        subject_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        date_created TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE CASCADE
      )
    ''');

    // 5. Tabla de PREGUNTAS
    await db.execute('''
      CREATE TABLE questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        test_id INTEGER NOT NULL,
        question_text TEXT NOT NULL,
        question_type TEXT NOT NULL, -- 'multiple', 'trueFalse', 'open'
        correct_answer TEXT, -- Puede ser 'A', 'B', 'V', 'F'
        weight REAL DEFAULT 1.0, -- Valoración asignada (default 1)
        FOREIGN KEY (test_id) REFERENCES tests (id) ON DELETE CASCADE
      )
    ''');

    // 6. Tabla de OPCIONES (Para preguntas de selección múltiple)
    await db.execute('''
      CREATE TABLE options (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question_id INTEGER NOT NULL,
        option_label TEXT NOT NULL, -- 'A', 'B', 'C'
        option_text TEXT NOT NULL,
        FOREIGN KEY (question_id) REFERENCES questions (id) ON DELETE CASCADE
      )
    ''');

    // 7. Tabla de RESULTADOS (La cabecera de la calificación)
    await db.execute('''
      CREATE TABLE results (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        test_id INTEGER NOT NULL,
        student_id INTEGER NOT NULL,
        total_score REAL NOT NULL,
        backup_image_path TEXT NOT NULL, -- Ruta local de la foto
        scan_date TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (test_id) REFERENCES tests (id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES students (id) ON DELETE CASCADE
      )
    ''');

    // 8. Tabla de DETALLE DE RESPUESTAS (Qué marcó en cada pregunta)
    // Esto es vital para el Excel y para saber en qué fallan más los alumnos
    await db.execute('''
      CREATE TABLE result_details (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        result_id INTEGER NOT NULL,
        question_id INTEGER NOT NULL,
        student_answer TEXT, -- Lo que leyó Gemini (ej: 'B')
        is_correct INTEGER NOT NULL, -- 1 si es correcto, 0 si no
        points_earned REAL NOT NULL,
        FOREIGN KEY (result_id) REFERENCES results (id) ON DELETE CASCADE,
        FOREIGN KEY (question_id) REFERENCES questions (id) ON DELETE CASCADE
      )
    ''');
  }

  // --- CRUD para Subjects ---

  Future<int> insertSubject(Subject subject) async {
    final db = await instance.database;
    return await db.insert('subjects', subject.toMap());
  }

  Future<List<Subject>> getAllSubjects() async {
    final db = await instance.database;
    final maps = await db.query('subjects', orderBy: 'name ASC');

    if (maps.isEmpty) {
      return [];
    }

    return List.generate(maps.length, (i) => Subject.fromMap(maps[i]));
  }

  Future<int> updateSubject(Subject subject) async {
    final db = await instance.database;
    return await db.update(
      'subjects',
      subject.toMap(),
      where: 'id = ?',
      whereArgs: [subject.id],
    );
  }

  Future<int> deleteSubject(int id) async {
    final db = await instance.database;
    return await db.delete(
      'subjects',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- CRUD para Students ---

  Future<int> insertStudent(Student student) async {
    final db = await instance.database;
    return await db.insert('students', student.toMap());
  }

  Future<List<Student>> getAllStudents() async {
    final db = await instance.database;
    final maps = await db.query('students', orderBy: 'name ASC');

    if (maps.isEmpty) {
      return [];
    }

    return List.generate(maps.length, (i) => Student.fromMap(maps[i]));
  }

  Future<int> updateStudent(Student student) async {
    final db = await instance.database;
    return await db.update(
      'students',
      student.toMap(),
      where: 'id = ?',
      whereArgs: [student.id],
    );
  }

  Future<int> deleteStudent(int id) async {
    final db = await instance.database;
    return await db.delete(
      'students',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Relación Subject-Student ---

  Future<void> addStudentToSubject(int subjectId, int studentId) async {
    final db = await instance.database;
    await db.insert(
      'subject_students',
      {'subject_id': subjectId, 'student_id': studentId},
      conflictAlgorithm: ConflictAlgorithm.ignore, // Ignora si ya existe
    );
  }

  Future<void> removeStudentFromSubject(int subjectId, int studentId) async {
    final db = await instance.database;
    await db.delete(
      'subject_students',
      where: 'subject_id = ? AND student_id = ?',
      whereArgs: [subjectId, studentId],
    );
  }

  Future<List<Student>> getStudentsForSubject(int subjectId) async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT s.* FROM students s
      INNER JOIN subject_students ss ON s.id = ss.student_id
      WHERE ss.subject_id = ?
      ORDER BY s.name ASC
    ''', [subjectId]);

    return List.generate(maps.length, (i) => Student.fromMap(maps[i]));
  }

  Future<List<Student>> getAvailableStudentsForSubject(int subjectId) async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT * FROM students s
      WHERE s.id NOT IN (
        SELECT ss.student_id FROM subject_students ss WHERE ss.subject_id = ?
      )
      ORDER BY s.name ASC
    ''', [subjectId]);

    return List.generate(maps.length, (i) => Student.fromMap(maps[i]));
  }

  // --- CRUD para Tests ---

  Future<int> insertTest(Test test) async {
    final db = await instance.database;
    return await db.insert('tests', test.toMap());
  }

  Future<List<Test>> getTestsForSubject(int subjectId) async {
    final db = await instance.database;
    final maps = await db.query(
      'tests',
      where: 'subject_id = ?',
      whereArgs: [subjectId],
      orderBy: 'date_created DESC',
    );

    if (maps.isEmpty) {
      return [];
    }

    return List.generate(maps.length, (i) => Test.fromMap(maps[i]));
  }

  Future<int> updateTest(Test test) async {
    final db = await instance.database;
    return await db.update(
      'tests',
      test.toMap(),
      where: 'id = ?',
      whereArgs: [test.id],
    );
  }

  Future<int> deleteTest(int id) async {
    final db = await instance.database;
    return await db.delete(
      'tests',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- CRUD para Questions y Options ---

  Future<int> insertQuestion(Question question) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      // Insert the question first
      final questionId = await txn.insert('questions', question.toMap());

      // Then, insert all its options
      for (final option in question.options) {
        final optionMap = option.toMap();
        optionMap['question_id'] = questionId; // Set the question_id
        await txn.insert('options', optionMap);
      }
      return questionId;
    });
  }

  Future<List<Question>> getQuestionsForTest(int testId) async {
    final db = await instance.database;
    // Get all questions for the test
    final List<Map<String, dynamic>> questionMaps = await db.query(
      'questions',
      where: 'test_id = ?',
      whereArgs: [testId],
      orderBy: 'id ASC',
    );

    // For each question, get its options if it's a multiple-choice question
    final List<Question> questions = [];
    for (final qMap in questionMaps) {
      final question = Question.fromMap(qMap);
      if (question.questionType == QuestionType.multiple) {
        final List<Map<String, dynamic>> optionMaps = await db.query(
          'options',
          where: 'question_id = ?',
          whereArgs: [question.id],
          orderBy: 'option_label ASC',
        );
        question.options = optionMaps.map((oMap) => Option.fromMap(oMap)).toList();
      }
      questions.add(question);
    }

    return questions;
  }

  Future<int> updateQuestion(Question question) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      // Update the question itself
      final int count = await txn.update(
        'questions',
        question.toMap(),
        where: 'id = ?',
        whereArgs: [question.id],
      );

      // Delete old options
      await txn.delete('options', where: 'question_id = ?', whereArgs: [question.id]);

      // Insert new options
      for (final option in question.options) {
        final optionMap = option.toMap();
        optionMap['question_id'] = question.id; // Set the question_id
        await txn.insert('options', optionMap);
      }
      return count;
    });
  }

  Future<int> deleteQuestion(int questionId) async {
    final db = await instance.database;
    // The ON DELETE CASCADE pragma should handle deleting the options automatically
    return await db.delete(
      'questions',
      where: 'id = ?',
      whereArgs: [questionId],
    );
  }

  // --- CRUD para Results y ResultDetails ---

  Future<int> insertResult(Result result, List<ResultDetail> details) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      // Insert the main result record
      final resultId = await txn.insert('results', result.toMap());

      // Insert all the details for that result
      for (final detail in details) {
        final detailMap = detail.toMap();
        detailMap['result_id'] = resultId; // Ensure the result_id is set
        await txn.insert('result_details', detailMap);
      }
      return resultId;
    });
  }

  Future<List<Result>> getResultsForTest(int testId) async {
    final db = await instance.database;
    final maps = await db.query(
      'results',
      where: 'test_id = ?',
      whereArgs: [testId],
      orderBy: 'scan_date DESC',
    );

    if (maps.isEmpty) {
      return [];
    }

    return List.generate(maps.length, (i) => Result.fromMap(maps[i]));
  }

  Future<List<Map<String, dynamic>>> getResultsForExcel() async {
    final db = await instance.database;
    final String query = '''
      SELECT
        s.name as student_name,
        sub.name as subject_name,
        sub.teacher_name as teacher_name,
        t.title as test_title,
        r.scan_date as scan_date,
        r.total_score as total_score
      FROM results r
      JOIN students s ON r.student_id = s.id
      JOIN tests t ON r.test_id = t.id
      JOIN subjects sub ON t.subject_id = sub.id
      ORDER BY r.scan_date DESC
    ''';
    return await db.rawQuery(query);
  }


  // Método helper para cerrar la DB
  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
