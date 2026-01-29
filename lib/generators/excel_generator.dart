// Importación de la librería para la generación de archivos Excel
import 'package:excel/excel.dart';

/// Clase encargada de generar archivos Excel con los resultados de las evaluaciones
class ExcelGenerator {

  /// Genera un archivo Excel a partir de una lista de resultados
  ///
  /// [resultsData] contiene la información de cada examen calificado,
  /// incluyendo datos del estudiante, materia, docente, prueba y nota final.
  ///
  /// Retorna el archivo Excel en memoria como una lista de bytes (List<int>)
  /// para su posterior descarga o compartición.
  static Future<List<int>?> generateResultsExcel(
      List<Map<String, dynamic>> resultsData) async {

    // Creación del archivo Excel
    final excel = Excel.createExcel();

    // Obtención de la hoja por defecto
    final Sheet sheet = excel[excel.getDefaultSheet()!];

    // ------------------ FILA DE ENCABEZADOS ------------------
    // Definición de las columnas del archivo Excel
    final headers = [
      'Estudiante',
      'Materia',
      'Docente',
      'Prueba',
      'Fecha de Calificación',
      'Nota Final'
    ];

    // Inserción de la fila de encabezados en la hoja
    sheet.appendRow(
      headers.map((header) => TextCellValue(header)).toList(),
    );

    // ------------------ FILAS DE DATOS ------------------
    // Inserción de los resultados de cada estudiante
    for (final rowData in resultsData) {

      // Construcción de una fila con los datos del resultado
      final row = [
        TextCellValue(rowData['student_name'] ?? ''),
        TextCellValue(rowData['subject_name'] ?? ''),
        TextCellValue(rowData['teacher_name'] ?? ''),
        TextCellValue(rowData['test_title'] ?? ''),
        TextCellValue(rowData['scan_date'] ?? ''),
        DoubleCellValue(rowData['total_score'] ?? 0.0),
      ];

      // Agrega la fila a la hoja de Excel
      sheet.appendRow(row);
    }

    // ------------------ GUARDADO DEL ARCHIVO ------------------
    // Guarda el archivo Excel en memoria con un nombre definido
    return excel.save(fileName: 'resultados_examenes.xlsx');
  }
}
