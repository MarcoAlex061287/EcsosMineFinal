import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:EcsosMine/config/app_config.dart';

class GeminiService {
  static const String _apiKey = AppConfig.geminiApiKey;

  // Helper privado para configurar el modelo de Gemini con soporte de temperatura y mimeType
  static GenerativeModel _getModel({
    double temperature = 0.7,
    String? responseMimeType,
  }) {
    return GenerativeModel(
      model: 'gemini-3.8-flash',
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: temperature,
        responseMimeType: responseMimeType,
      ),
    );
  }

  /// 1. Método para la Galería 3D y Escenarios 3D (Consultas de texto y tutor virtual)[cite: 6, 8]
  static Future<String> generarRespuesta(String prompt) async {
    int intentos = 0;
    const maxIntentos = 3;

    while (intentos < maxIntentos) {
      try {
        intentos++;
        final model = _getModel(temperature: 0.7);
        final response = await model.generateContent([Content.text(prompt)]);
        
        if (response.text != null && response.text!.trim().isNotEmpty) {
          return response.text!.trim();
        }
      } catch (e) {
        debugPrint('Error intento $intentos en Gemini (generarRespuesta): $e');
        if (intentos >= maxIntentos) {
          return "El Tutor IA experimenta alta demanda en este momento. Por favor, intenta de nuevo en unos segundos.";
        }
        await Future.delayed(const Duration(milliseconds: 1500));
      }
    }

    return "No se pudo establecer comunicación con el Tutor IA.";
  }

  /// 2. Método para generar escenarios específicos por Rol y Tema en Simulacro de Crisis[cite: 8]
  static Future<Map<String, dynamic>?> generateCustomScenario({
    required String role,
    required String tema,
    required int nivel,
    required bool esRemediacion,
  }) async {
    int intentos = 0;
    const maxIntentos = 3;
    final int seed = DateTime.now().microsecondsSinceEpoch;

    final prompt = '''
Eres el docente evaluador de "Fundamentos de la Minería I".
Genera un caso práctico de evaluación en minería REAL Y ÚNICO con estos parámetros:
- Rol: $role
- Tema/Escenario: $tema
- Nivel de dificultad: $nivel de 5
- Modo remediación: $esRemediacion
- Semilla aleatoria: $seed

REGLA ESTRICTA: Redacta textos reales e inéditos.

Devuelve ÚNICAMENTE un JSON estricto con esta estructura exacta:
{
  "title": "Un título técnico específico y real para el caso",
  "description": "Explicación de la situación o problema operativo en la mina",
  "option_a": "Primera opción técnica de respuesta real",
  "option_b": "Segunda opción técnica de respuesta real",
  "option_c": "Tercera opción técnica de respuesta real",
  "correct_option": 0,
  "feedback": "Justificación técnica del por qué esta opción es la correcta"
}
''';

    while (intentos < maxIntentos) {
      try {
        intentos++;
        final model = _getModel(
          temperature: 0.8,
          responseMimeType: 'application/json',
        );

        final response = await model.generateContent([Content.text(prompt)]);

        if (response.text != null && response.text!.isNotEmpty) {
          final Map<String, dynamic> data = jsonDecode(response.text!);
          return data;
        }
      } catch (e) {
        debugPrint('Error intento $intentos en Gemini (generateCustomScenario): $e');
        if (intentos < maxIntentos) {
          await Future.delayed(const Duration(milliseconds: 1500));
        }
      }
    }

    return null;
  }

  /// 3. Método para generar escenarios generales basados en el PEA[cite: 6, 8]
  static Future<Map<String, dynamic>?> generateScenario(int nivel) async {
    return generateCustomScenario(
      role: 'Jefe de Minas',
      tema: 'Seguridad Operativa y Generalidades',
      nivel: nivel,
      esRemediacion: false,
    );
  }

  /// 4. Método para obtener retroalimentación pedagógica en errores[cite: 6, 8]
  static Future<String> getFeedback({
    required String role,
    required int nivel,
    required String tituloCaso,
    required String opcionSeleccionada,
    required String opcionCorrecta,
    String? feedbackLocal,
  }) async {
    int intentos = 0;
    const maxIntentos = 3;

    final prompt = '''
Eres el "Profe Teo" del IST Superarse. El alumno cometió un error.
- Rol: $role
- Nivel Actual: $nivel
- Caso: "$tituloCaso"
- Selección incorrecta: "$opcionSeleccionada"
- Opción correcta: "$opcionCorrecta"

Genera una explicación breve, técnica y pedagógica (máximo 3 oraciones) de por qué falló y por qué la opción correcta es la adecuada.
''';

    while (intentos < maxIntentos) {
      try {
        intentos++;
        final model = _getModel(temperature: 0.5);
        final response = await model.generateContent([Content.text(prompt)]);

        if (response.text != null && response.text!.trim().isNotEmpty) {
          return response.text!.trim();
        }
      } catch (e) {
        debugPrint('Error intento $intentos en Gemini (getFeedback): $e');
        if (intentos < maxIntentos) {
          await Future.delayed(const Duration(milliseconds: 1500));
        }
      }
    }

    return feedbackLocal ??
        'La opción correcta según normativa técnica es: "$opcionCorrecta".';
  }
}