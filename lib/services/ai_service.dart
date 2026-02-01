import 'dart:convert'; // Necesario para codificar y decodificar JSON.
import 'dart:io'; // Necesario para trabajar con archivos, como la imagen que se va a escanear.
import 'package:flutter/foundation.dart'; // Proporciona la función `debugPrint` para un logging seguro.
import 'package:google_generative_ai/google_generative_ai.dart'; // El SDK oficial de Google para interactuar con Gemini.

/// La clase `AIService` centraliza toda la comunicación con la API de Google Gemini.
/// Su propósito es abstraer la complejidad de las llamadas a la IA, de modo que el resto de la app
/// simplemente pueda llamar a un método como `scanAnswers` sin preocuparse por los detalles de la implementación.
class AIService {
  // --- Clave de API de Google Gemini ---
  // ¡ADVERTENCIA DE SEGURIDAD! Nunca dejes una clave de API directamente en el código
  // en una aplicación de producción que vayas a subir a un repositorio público (como GitHub).
  // Cualquiera podría robarla y usarla, generando costos en tu cuenta.
  // Para este proyecto de estudio, está bien, pero en un entorno real, deberías cargarla
  // desde un lugar seguro (por ejemplo, usando variables de entorno con `flutter_dotenv`).
  static const String _apiKey = 'AIzaSyDPTDPUKoUCwjogUYsMHyp0cNGJ0IKjhV0';

  // --- Instancia del Modelo Generativo ---
  // Esta es la instancia del modelo de IA con el que interactuaremos.
  final GenerativeModel _model;

  // --- Constructor de la Clase ---
  // Cuando se crea una instancia de `AIService`, se inicializa el `GenerativeModel`.
  AIService()
      : _model = GenerativeModel(
          // Se especifica el modelo a usar. 'gemini-flash-latest' es un modelo rápido y multimodal
          // que puede procesar tanto texto como imágenes, ideal para este caso de uso.
          model: 'gemini-flash-latest',
          // Se pasa la clave de API para autenticar las solicitudes.
          apiKey: _apiKey,
        );

  /// Analiza la imagen de una hoja de respuestas y devuelve un mapa con los números de pregunta y las respuestas.
  ///
  /// [imageFile]: El archivo de imagen (File) de la hoja de respuestas tomada con la cámara.
  /// Retorna un `Future<Map<String, String>>` donde la clave es el número de la pregunta y el valor es la respuesta marcada.
  Future<Map<String, String>> scanAnswers(File imageFile) async {
    // --- Ingeniería de Prompt ---
    // Este es el corazón de la interacción con la IA. Le damos instrucciones muy precisas
    // sobre qué hacer con la imagen y, lo más importante, en qué formato debe devolver la respuesta.
    final prompt = TextPart(
      "Analiza esta imagen de una hoja de respuestas de un examen. "
      "Identifica las marcas hechas por el estudiante para cada pregunta numerada. "
      "Devuélveme únicamente un objeto JSON donde la clave sea el número de la pregunta (como string) "
      "y el valor sea la opción que se marcó (ej: 'A', 'B', 'V', 'F'). "
      "Si una pregunta no tiene una marca clara, usa 'null' como valor. "
      "No incluyas explicaciones ni texto adicional, solo el objeto JSON. Ejemplo de respuesta: {\"1\": \"A\", \"2\": \"C\", \"3\": null}"
    );

    // --- Preparación de la Imagen ---
    // La API no acepta un objeto `File` directamente. Necesitamos leer la imagen
    // y convertirla en una secuencia de bytes (un `Uint8List`).
    final imageBytes = await imageFile.readAsBytes();
    // Creamos un `DataPart`, que es el formato que el SDK de Gemini espera para datos de imagen.
    // Le especificamos el tipo MIME ('image/jpeg') y le pasamos los bytes de la imagen.
    final imagePart = DataPart('image/jpeg', imageBytes);

    // --- Bloque de Ejecución y Manejo de Errores ---
    // Usamos un bloque `try-catch` para manejar posibles errores de red o de la API de forma segura.
    try {
      // Enviamos la solicitud a Gemini. Es una petición multimodal, por lo que pasamos
      // una lista que contiene tanto el `prompt` de texto como la `imagePart` de la imagen.
      final response = await _model.generateContent([Content.multi([prompt, imagePart])]);
      
      // Extraemos el texto de la respuesta de la IA.
      final jsonString = response.text;
      if (jsonString == null) {
        // Si la IA no devuelve nada, lanzamos una excepción para notificar a la UI.
        throw Exception('La respuesta de la IA fue nula.');
      }

      // --- Limpieza y Decodificación del JSON ---
      // A veces, la IA puede devolver el JSON rodeado de texto o saltos de línea (ej: ```json

      // Nuestro método `_extractJson` se asegura de extraer únicamente la parte que es un objeto JSON válido.
      final cleanedJson = _extractJson(jsonString);
      // Usamos el decodificador de JSON de Dart para convertir el string en un objeto `Map`.
      final decodedJson = json.decode(cleanedJson) as Map<String, dynamic>;

      // Nos aseguramos de que todos los valores del mapa sean de tipo `String`.
      // Si la IA devuelve `null` para una pregunta, lo convertimos al string 'null'.
      final resultMap = decodedJson.map((key, value) {
        return MapEntry(key, value?.toString() ?? 'null');
      });

      return resultMap;

    } catch (e) {
      // Si ocurre cualquier error durante la comunicación con la API, lo imprimimos
      // en la consola de depuración para poder diagnosticarlo.
      debugPrint('Error al comunicarse con la IA: $e');
      // Volvemos a lanzar la excepción para que la capa de UI (la pantalla) pueda capturarla
      // y mostrar un mensaje de error al usuario (ej: un SnackBar).
      rethrow;
    }
  }

  /// Extrae una subcadena que representa un objeto JSON de un texto más largo.
  ///
  /// [rawText]: El texto crudo devuelto por la IA.
  /// Retorna la primera ocurrencia de un bloque que empieza con `{` y termina con `}`.
  String _extractJson(String rawText) {
    // Busca el índice del primer carácter de apertura de un JSON.
    final startIndex = rawText.indexOf('{');
    // Busca el índice del último carácter de cierre de un JSON.
    final endIndex = rawText.lastIndexOf('}');

    // Si ambos caracteres se encuentran, extrae la subcadena que contiene el JSON.
    if (startIndex != -1 && endIndex != -1) {
      return rawText.substring(startIndex, endIndex + 1);
    }
    
    // Si no se encuentra un JSON válido, devuelve un objeto JSON vacío para evitar errores de parseo más adelante.
    return '{}';
  }
}
