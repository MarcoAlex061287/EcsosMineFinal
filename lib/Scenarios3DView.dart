import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:EcsosMine/agents/gemini_service.dart';

class Scenarios3DView extends StatefulWidget {
  const Scenarios3DView({super.key});

  @override
  State<Scenarios3DView> createState() => _Scenarios3DViewState();
}

class _Scenarios3DViewState extends State<Scenarios3DView> {
  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _isListening = false;
  bool _isLoadingAi = false;
  bool _mostrarVentanaChat = false;

  final TextEditingController _mensajeController = TextEditingController();

  final List<Map<String, String>> _escenarios = [
    {
      'id': 'tunel_extraccion',
      'nombre': 'Túnel de Extracción Principal',
      'categoria': 'Infraestructura Subterránea',
      'url': 'assets/models/GameObject.glb',
      'descripcion': 'El monitoreo constante de los pernos de roca y la velocidad del flujo de aire son vitales para evitar desprendimientos y acumulación de gases en el túnel principal de extracción.',
    },
    {
      'id': 'zona_refugio',
      'nombre': 'Zona de Evacuación y Refugio',
      'categoria': 'Seguridad y Rescate',
      'url': 'assets/models/GameObject.glb',
      'descripcion': 'Los principales riesgos estructurales y de ventilación son el bloqueo de las rutas de escape por caídas de roca y la pérdida de sobrepresión en el refugio.',
    },
    {
      'id': 'frente_perforacion',
      'nombre': 'Frente de Perforación y Voladura',
      'categoria': 'Operación Activa',
      'url': 'assets/models/GameObject.glb',
      'descripcion': 'Se requiere verificar la estabilidad de la corona y los parámetros de perforación para prevenir deslizamientos inesperados en el frente activo.',
    },
  ];

  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage("es-ES");
  }

  Future<void> _enviarPreguntaAlTutor(String textoPregunta) async {
    if (textoPregunta.trim().isEmpty) return;

    final escenarioActual = _escenarios[_currentIndex];
    setState(() {
      _isLoadingAi = true;
    });

    final prompt = '''
Eres el Tutor Virtual de Minería del IST Superarse.
Escenario actual: "${escenarioActual['nombre']}".
Descripción: "${escenarioActual['descripcion']}".
Pregunta del estudiante: "$textoPregunta"

Responde de forma técnica, clara y concisa (máximo 3 oraciones).
''';

    try {
      final respuesta = await GeminiService.generarRespuesta(prompt);
      setState(() {
        _escenarios[_currentIndex]['descripcion'] = respuesta;
        _isLoadingAi = false;
      });
      _tts.stop();
      _tts.speak(respuesta);
    } catch (e) {
      setState(() {
        _isLoadingAi = false;
      });
    }
    _mensajeController.clear();
  }

  void _escucharVozChat() async {
    if (_isListening) {
      _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    bool disponible = await _speech.initialize(
      onError: (val) => setState(() => _isListening = false),
      onStatus: (val) {
        if (val == 'done' || val == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );

    if (disponible) {
      setState(() => _isListening = true);
      await _speech.listen(
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        onResult: (val) {
          if (val.recognizedWords.isNotEmpty) {
            _mensajeController.text = val.recognizedWords;
            if (val.finalResult) {
              setState(() => _isListening = false);
              _enviarPreguntaAlTutor(val.recognizedWords);
            }
          }
        },
      );
    }
  }

  @override
  void dispose() {
    _tts.stop();
    _speech.stop();
    _mensajeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final escenarioActual = _escenarios[_currentIndex];
    const Color cyanColor = Color(0xFF00E5FF);

    return Scaffold(
      backgroundColor: const Color(0xFF0D131A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16222F),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: cyanColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'ESCENARIOS 3D',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
            letterSpacing: 1.1,
          ),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  // 1. TARJETA CONTENEDORA PRINCIPAL 3D
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF16222F),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cyanColor.withValues(alpha: 0.3), width: 1),
                      ),
                      child: Stack(
                        children: [
                          // Visor 3D con AR nativo integrado
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: ModelViewer(
                                key: ValueKey(_currentIndex),
                                src: escenarioActual['url']!,
                                alt: escenarioActual['nombre']!,
                                ar: true,
                                arModes: const ['scene-viewer', 'quick-look', 'webxr'],
                                autoRotate: true,
                                cameraControls: true,
                                backgroundColor: Colors.transparent,
                              ),
                            ),
                          ),

                          // Cabecera superior dentro de la tarjeta con descripción y guía de preguntas
                          Positioned(
                            top: 16,
                            left: 16,
                            right: 60,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      escenarioActual['categoria']!.toUpperCase(),
                                      style: const TextStyle(
                                        color: cyanColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF132838),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: cyanColor.withValues(alpha: 0.5)),
                                      ),
                                      child: Text(
                                        '${_currentIndex + 1} / ${_escenarios.length}',
                                        style: const TextStyle(
                                          color: cyanColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  escenarioActual['nombre']!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Explora el entorno 3D, evalúa los riesgos operativos y realiza preguntas interactivas al Tutor IA usando la burbuja inferior.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // FLECHA IZQUIERDA (A los lados de la imagen 3D)
                          Positioned(
                            left: 8,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF16222F).withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: cyanColor.withValues(alpha: 0.5)),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: cyanColor, size: 18),
                                  onPressed: () {
                                    setState(() {
                                      if (_currentIndex > 0) {
                                        _currentIndex--;
                                      } else {
                                        _currentIndex = _escenarios.length - 1;
                                      }
                                      _mostrarVentanaChat = false;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ),

                          // FLECHA DERECHA (A los lados de la imagen 3D)
                          Positioned(
                            right: 8,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: cyanColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.black, size: 18),
                                  onPressed: () {
                                    setState(() {
                                      if (_currentIndex < _escenarios.length - 1) {
                                        _currentIndex++;
                                      } else {
                                        _currentIndex = 0;
                                      }
                                      _mostrarVentanaChat = false;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // VENTANA FLOTANTE DE CHAT (Estilo Messenger)
            if (_mostrarVentanaChat)
              Positioned(
                bottom: 80,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF132838).withValues(alpha: 0.98),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cyanColor.withValues(alpha: 0.7), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.6),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Image.asset(
                                  'assets/images/assistant/avatar_idle.png',
                                  width: 26,
                                  height: 26,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.auto_awesome, color: cyanColor, size: 20),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'TUTOR VIRTUAL (GEMINI)',
                                style: TextStyle(
                                  color: cyanColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _mostrarVentanaChat = false;
                              });
                            },
                            child: const Icon(Icons.close, color: Colors.white70, size: 20),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 100),
                        child: SingleChildScrollView(
                          child: _isLoadingAi
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(8.0),
                                    child: CircularProgressIndicator(color: cyanColor, strokeWidth: 2),
                                  ),
                                )
                              : Text(
                                  escenarioActual['descripcion']!,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    height: 1.4,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 38,
                              child: TextField(
                                controller: _mensajeController,
                                style: const TextStyle(color: Colors.white, fontSize: 12),
                                decoration: InputDecoration(
                                  hintText: 'Escribe tu pregunta...',
                                  hintStyle: const TextStyle(color: Colors.white54, fontSize: 11),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                                  filled: true,
                                  fillColor: const Color(0xFF0D131A),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(color: Colors.white24),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(color: cyanColor),
                                  ),
                                ),
                                onSubmitted: (value) => _enviarPreguntaAlTutor(value),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          // Botón de micrófono
                          SizedBox(
                            height: 38,
                            width: 38,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _isListening ? Colors.redAccent : const Color(0xFF16222F),
                                foregroundColor: _isListening ? Colors.white : cyanColor,
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  side: BorderSide(color: _isListening ? Colors.redAccent : cyanColor),
                                ),
                              ),
                              onPressed: _escucharVozChat,
                              child: Icon(_isListening ? Icons.mic : Icons.mic_none_rounded, size: 18),
                            ),
                          ),
                          const SizedBox(width: 6),
                          // Botón de enviar
                          SizedBox(
                            height: 38,
                            width: 38,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: cyanColor,
                                foregroundColor: Colors.black,
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _enviarPreguntaAlTutor(_mensajeController.text),
                              child: const Icon(Icons.send_rounded, size: 16),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

            // BURBUJA FLOTANTE DEL TUTOR (ALINEADA A LA MISMA ALTURA DEL ICONO DE RA DERECHO)
            Positioned(
              bottom: 12,
              left: 16,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _mostrarVentanaChat = !_mostrarVentanaChat;
                  });
                },
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: cyanColor, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.6),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                    image: const DecorationImage(
                      image: AssetImage('assets/images/assistant/avatar_idle.png'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}