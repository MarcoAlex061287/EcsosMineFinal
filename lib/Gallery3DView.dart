import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:EcsosMine/agents/gemini_service.dart';
import 'package:EcsosMine/database/visor_inspection_page.dart';
import 'package:EcsosMine/floating_answer_card.dart';

class Gallery3DView extends StatefulWidget {
  const Gallery3DView({super.key});

  @override
  State<Gallery3DView> createState() => _Gallery3DViewState();
}

class _Gallery3DViewState extends State<Gallery3DView> {
  final FlutterTts _flutterTts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();

  int _currentIndex = 0;
  bool _isListening = false;
  bool _isLoadingIA = false;
  
  String _iaResponse = "¡Hola! Selecciona una de las preguntas que están abajo y pon a prueba tus conocimientos sobre este equipo.";
  String _preguntaActiva = "";
  List<String> _preguntasSugeridas = [];

  final List<Map<String, String>> _historialEvaluaciones = [];
  int _totalIntentos = 0;
  int _totalCorrectas = 0;

  final List<Map<String, String>> _items = [
    {
      'name': 'Casco con Lámpara',
      'model': 'assets/models/casco-lampara.glb',
      'desc': 'Elemento de protección personal e iluminación para minería subterránea.',
    },
    {
      'name': 'Linterna de Mano',
      'model': 'assets/models/Flashlight.glb',
      'desc': 'Elemento personal e iluminación para inspecciones y trabajos en minería subterránea.',
    },
    {
      'name': 'Carrito',
      'model': 'assets/models/carrito.glb',
      'desc': 'Elemento de transporte de materiales y trabajos en minería subterránea.',
    },
    {
      'name': 'Dinamita',
      'model': 'assets/models/dinamita.glb',
      'desc': 'Elemento de explosivos para trabajos de voladura en minería subterránea.',
    },
    {
      'name': 'Pala y Pico',
      'model': 'assets/models/pala-pico.glb',
      'desc': 'Herramientas para trabajos de minería subterránea.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _initTts();
    _generarPreguntasIniciales();
  }

  void _initTts() async {
    await _flutterTts.setLanguage("es-ES");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.5);
  }

  void _speak(String text) async {
    await _flutterTts.stop();
    if (text.isNotEmpty) {
      await _flutterTts.speak(text);
    }
  }

  void _mostrarVentanaFlotanteTutor({required String titulo, required String mensaje}) {
    _speak("$titulo. $mensaje");
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF16222F),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF10B981), width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF10B981).withValues(alpha: 0.2),
                  blurRadius: 20,
                  spreadRadius: 2,
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF10B981), width: 2.5),
                    image: const DecorationImage(
                      image: AssetImage('assets/images/assistant/avatar_idle.png'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  titulo,
                  style: const TextStyle(
                    color: Color(0xFF10B981),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      mensaje,
                      style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('ENTENDIDO', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _alCambiarDeEquipo(int nuevoIndex) {
    setState(() {
      _currentIndex = nuevoIndex;
      _preguntaActiva = "";
      _preguntasSugeridas.clear();
      _iaResponse = "Cargando preguntas de evaluación sobre ${_items[_currentIndex]['name']}...";
    });

    _generarPreguntasIniciales();
  }

  Future<void> _generarPreguntasIniciales() async {
    setState(() => _isLoadingIA = true);
    final currentItem = _items[_currentIndex];

    final prompt = '''
Eres el Tutor Virtual de Minería del IST Superarse.
El estudiante está observando el equipo minero: "${currentItem['name']}".
Genera EXACTAMENTE 3 preguntas técnicas de evaluación cortas Exclusivamente relacionadas con el equipo "${currentItem['name']}" (uso, seguridad, características).
Devuelve ÚNICAMENTE un arreglo JSON estricto de strings con las 3 preguntas, sin introducciones ni marcas markdown de código.
Ejemplo de formato esperado: ["¿Pregunta 1?", "¿Pregunta 2?", "¿Pregunta 3?"]
''';

    try {
      final respuestaRaw = await GeminiService.generarRespuesta(prompt);
      final jsonLimpio = respuestaRaw.replaceAll('```json', '').replaceAll('```', '').trim();
      List<dynamic> listaParsed = jsonDecode(jsonLimpio);

      setState(() {
        _preguntasSugeridas = listaParsed.map((e) => e.toString()).toList();
        _iaResponse = "He generado 3 preguntas para ti sobre ${currentItem['name']}. Selecciona una opción abajo para responder.";
        _preguntaActiva = "";
        _isLoadingIA = false;
      });
    } catch (e) {
      setState(() {
        _preguntasSugeridas = [
          "¿Cuál es la función principal de ${currentItem['name']}?",
          "¿Qué equipo de EPP se requiere para operarlo?",
          "¿Qué protocolo de seguridad aplica antes de usarlo?"
        ];
        _iaResponse = "Se ha activado el banco local de preguntas debido a un problema de conexión. Selecciona una opción.";
        _isLoadingIA = false;
      });
      
      _mostrarVentanaFlotanteTutor(
        titulo: 'AVISO DE CONEXIÓN',
        mensaje: 'NO PUDE EVALUAR TU RESPUESTA POR UN PROBLEMA DE CONEXIÓN o generar las preguntas dinámicas. Se han cargado preguntas de respaldo localmente.',
      );
    }
  }

  void _seleccionarPregunta(String pregunta) {
    setState(() {
      _preguntaActiva = pregunta;
      _iaResponse = "Pregunta seleccionada: \"$pregunta\"\n\nPresiona el botón verde de micrófono abajo y da tu respuesta.";
    });
    _speak(pregunta);
  }

  void _evaluarRespuestaEstudiante(String respuestaAlumno) async {
    if (_preguntaActiva.isEmpty) {
      setState(() {
        _iaResponse = "Por favor, selecciona primero una pregunta antes de dar tu respuesta.";
      });
      return;
    }

    setState(() => _isLoadingIA = true);
    final currentItem = _items[_currentIndex];

    final prompt = '''
Eres el Tutor Virtual de Minería del IST Superarse.
Equipo evaluado: "${currentItem['name']}".
Pregunta realizada al estudiante: "$_preguntaActiva".
Respuesta dada por el estudiante por voz: "$respuestaAlumno".

Evalúa si la respuesta del estudiante es técnicamente correcta, incompleta o incorrecta. 
Proporciona una retroalimentación breve, constructiva y educativa (máximo 3 oraciones).
''';

    try {
      final evaluacion = await GeminiService.generarRespuesta(prompt);
      
      _totalIntentos++;
      bool esCorrecta = !evaluacion.toLowerCase().contains("incorrecta") && !evaluacion.toLowerCase().contains("error");
      if (esCorrecta) _totalCorrectas++;

      _historialEvaluaciones.add({
        'equipo': currentItem['name'] ?? '',
        'pregunta': _preguntaActiva,
        'respuesta': respuestaAlumno,
        'evaluacion': evaluacion,
      });

      setState(() {
        _iaResponse = evaluacion;
        _isLoadingIA = false;
      });
      _speak(evaluacion);
    } catch (e) {
      setState(() {
        _iaResponse = "No pude evaluar tu respuesta por un problema de conexión. Inténtalo de nuevo.";
        _isLoadingIA = false;
      });

      _mostrarVentanaFlotanteTutor(
        titulo: 'PROBLEMA DE CONEXIÓN',
        mensaje: 'NO PUDE EVALUAR TU RESPUESTA POR UN PROBLEMA DE CONEXIÓN. Por favor, verifica tu red e inténtalo nuevamente.',
      );
    }
  }

  void _escucharVoz() async {
    await _flutterTts.stop();
    bool available = await _speech.initialize(
      onError: (val) => setState(() => _isListening = false),
      onStatus: (val) {
        if (val == 'done' || val == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );

    if (available) {
      setState(() => _isListening = true);
      await _speech.listen(
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        onResult: (val) {
          // CORRECCIÓN: Se eliminó cualquier propiedad inexistente. 
          // Se valida directamente si es un resultado final y si tiene texto reconocido.
          if (val.finalResult && val.recognizedWords.isNotEmpty) {
            setState(() => _isListening = false);
            _evaluarRespuestaEstudiante(val.recognizedWords);
          }
        },
      );
    } else {
      setState(() => _isListening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = _items[_currentIndex];

    return Scaffold(
      backgroundColor: const Color(0xFF0D131A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16222F),
        elevation: 0,
        title: const Text(
          'GALERÍA 3D DE EQUIPOS',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            debugPrint("--- DATOS ALMACENADOS PARA PDF (GALERÍA 3D) ---");
            debugPrint("Total intentos: $_totalIntentos");
            debugPrint("Aciertos: $_totalCorrectas");
            debugPrint("Historial: ${jsonEncode(_historialEvaluaciones)}");

            Navigator.pop(context);
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            children: [
              // 1. VISOR DE MODELO 3D
              Expanded(
                flex: 5,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF16222F),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: ModelViewer(
                          key: ValueKey(currentItem['model']),
                          src: currentItem['model']!,
                          alt: currentItem['name']!,
                          ar: true,
                          autoRotate: true,
                          cameraControls: true,
                          backgroundColor: Colors.transparent,
                        ),
                      ),
                      Positioned(
                        left: 8,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: IconButton(
                            style: IconButton.styleFrom(backgroundColor: Colors.black54),
                            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.amberAccent),
                            onPressed: () {
                              int prev = (_currentIndex - 1 + _items.length) % _items.length;
                              _alCambiarDeEquipo(prev);
                            },
                          ),
                        ),
                      ),
                      Positioned(
                        right: 8,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: IconButton(
                            style: IconButton.styleFrom(backgroundColor: Colors.black54),
                            icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.amberAccent),
                            onPressed: () {
                              int next = (_currentIndex + 1) % _items.length;
                              _alCambiarDeEquipo(next);
                            },
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
                          ),
                          child: Text(
                            currentItem['name']!,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // 2. BOTÓN DE MODO INSPECCIÓN
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF10B981)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.fact_check_outlined, color: Color(0xFF10B981), size: 18),
                  label: const Text(
                    'IR A MODO INSPECCIÓN / EVALUACIÓN COMPLETA',
                    style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => VisorInspeccionPage()),
                    );
                  },
                ),
              ),

              const SizedBox(height: 8),

              // 3. SECCIÓN TUTOR VIRTUAL
              Expanded(
                flex: 2,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16222F),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFF10B981), width: 2),
                              image: const DecorationImage(
                                image: AssetImage('assets/images/assistant/avatar_idle.png'),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'TUTOR VIRTUAL DE MINERÍA',
                            style: TextStyle(
                              color: Color(0xFF10B981),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: SingleChildScrollView(
                          child: _isLoadingIA
                              ? const Padding(
                                  padding: EdgeInsets.only(top: 5),
                                  child: Center(
                                    child: CircularProgressIndicator(color: Color(0xFF10B981), strokeWidth: 2),
                                  ),
                                )
                              : Text(
                                  '"$_iaResponse"',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    height: 1.3,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // 4. PREGUNTAS SUGERIDAS ADAPTADAS CON FloatingAnswerCard
              SizedBox(
                height: 220,
                child: _isLoadingIA
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)))
                    : ListView.builder(
                        itemCount: _preguntasSugeridas.length,
                        itemBuilder: (context, index) {
                          final pregunta = _preguntasSugeridas[index];
                          final isSelected = pregunta == _preguntaActiva;
                          return FloatingAnswerCard(
                            texto: pregunta,
                            isSelected: isSelected,
                            onTap: () => _seleccionarPregunta(pregunta),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 8),

              // 5. BOTÓN DE MICRÓFONO
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isListening ? Colors.redAccent : const Color(0xFF10B981),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(_isListening ? Icons.mic : Icons.mic_none_rounded, color: Colors.black, size: 18),
                  label: Text(
                    _isListening ? 'ESCUCHANDO TU RESPUESTA...' : 'RESPONDER AL TUTOR POR VOZ',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                  onPressed: _escucharVoz,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}