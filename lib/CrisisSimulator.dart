import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:EcsosMine/database/database_helper.dart';
import 'package:EcsosMine/floating_answer_card.dart';
import 'package:EcsosMine/agents/gemini_service.dart';
import 'package:EcsosMine/models/tipos_escenarios.dart';

class CrisisSimulator extends StatefulWidget {
  final String username;

  const CrisisSimulator({
    super.key,
    this.username = 'Marco Chicaiza',
  });

  @override
  State<CrisisSimulator> createState() => _CrisisSimulatorState();
}

class _CrisisSimulatorState extends State<CrisisSimulator> {
  final List<String> _roles = [
    'Supervisor HSEQ',
    'Jefe de Minas',
    'Geólogo de Mina',
    'Ingeniero de Planta',
  ];

  final Set<String> _rolesBloqueados = {};
  final Map<String, int> _puntajesPorRol = {};

  String? _selectedRole;

  List<String> _escenariosDisponiblesIA = [
    'Inundación en Socavón',
    'Falla en Sistema de Ventilación',
    'Desprendimiento de Rocas en Galería',
    'Fuga de Gases Peligrosos',
    'Fallo del Sistema Eléctrico Principal',
    'Derrame de Cianuro en Planta'
  ];
  final List<String> _escenariosUsadosIA = [];
  String _nombreEscenarioActualIA = 'Seguridad General Operativa';

  int _currentNivel = 1;
  int _intentosRestantes = 2;
  int _totalIntentosAcumulados = 0;
  int _totalFallosAcumulados = 0;
  int _respuestasCorrectasRol = 0;

  bool _isRemediation = false;
  bool _isLoading = false;
  bool _evaluacionIniciada = false;
  Map<String, dynamic>? _currentScenario;

  final List<String> _preguntasRealizadas = [];

  final FlutterTts _flutterTts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _speechInitialized = false;
  bool _isProcessing = false;
  String _lastRecognizedWords = "";

  @override
  void initState() {
    super.initState();
    _initAudioEngines();
  }

  void _initAudioEngines() async {
    await _flutterTts.setLanguage("es-ES");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.5);

    _speechInitialized = await _speech.initialize(
      onError: (val) {
        if (mounted) setState(() => _isListening = false);
      },
      onStatus: (val) {
        if (val == 'done' || val == 'notListening') {
          if (mounted) setState(() => _isListening = false);
        }
      },
    );
  }

  Future<void> _hablarTexto(String texto) async {
    await _flutterTts.stop();
    await _flutterTts.speak(texto);
  }

  String _obtenerSiguienteEscenarioIA() {
    if (_escenariosDisponiblesIA.isEmpty) {
      _escenariosDisponiblesIA = List.from(_escenariosUsadosIA);
      _escenariosUsadosIA.clear();
    }
    _escenariosDisponiblesIA.shuffle();
    String seleccionado = _escenariosDisponiblesIA.removeAt(0);
    _escenariosUsadosIA.add(seleccionado);
    return seleccionado;
  }

  Map<String, dynamic>? _obtenerEscenarioDeBancoLocal() {
    try {
      final coincidencias = ScenariosBank.todosLosEscenarios.where((sc) {
        return sc['role'] == _selectedRole && sc['nivel'] == _currentNivel;
      }).toList();

      if (coincidencias.isNotEmpty) {
        final randomItem = coincidencias[Random().nextInt(coincidencias.length)];
        return Map<String, dynamic>.from(randomItem);
      }
    } catch (e) {
      debugPrint("Error consultando ScenariosBank local: $e");
    }
    return null;
  }

  Future<Map<String, dynamic>?> _generarPreguntaConIA({required bool esRemediacion}) async {
    int intentos = 3;
    while (intentos > 0) {
      try {
        final Map<String, dynamic>? data = await GeminiService.generateCustomScenario(
          role: _selectedRole ?? 'Jefe de Minas',
          tema: _nombreEscenarioActualIA,
          nivel: _currentNivel,
          esRemediacion: esRemediacion,
        );

        if (data != null) {
          final String title = data['title'] ?? '';
          final String description = data['description'] ?? '';
          final String optA = data['option_a'] ?? '';
          final String optB = data['option_b'] ?? '';
          final String optC = data['option_c'] ?? '';
          final int correctOpt = int.tryParse(data['correct_option']?.toString() ?? '0') ?? 0;
          final String feedback = data['feedback'] ?? '';

          if (title.isNotEmpty && 
              description.isNotEmpty && 
              optA.isNotEmpty && 
              !title.contains("Título corto") && 
              !optA.contains("Primera alternativa")) {
            
            String formattedTitle = esRemediacion && !title.startsWith("REMEDIACIÓN:") ? "REMEDIACIÓN: $title" : title;
            
            if (!_preguntasRealizadas.contains(formattedTitle)) {
              return {
                'title': formattedTitle,
                'description': description,
                'option_a': optA,
                'option_b': optB,
                'option_c': optC,
                'correct_option': correctOpt.clamp(0, 2),
                'feedback': feedback,
              };
            }
          }
        }
      } catch (e) {
        debugPrint("Error al generar pregunta con Gemini (intento $intentos): $e");
      }
      intentos--;
    }
    return null;
  }

  Future<void> _cargarEscenario({bool esRemediacion = false}) async {
    _flutterTts.stop();

    setState(() {
      _isLoading = true;
      _isRemediation = esRemediacion;
      _currentScenario = null;
      _isProcessing = false;
      _lastRecognizedWords = "";
      if (!esRemediacion) {
        _nombreEscenarioActualIA = _obtenerSiguienteEscenarioIA();
      }
    });

    Map<String, dynamic>? scenarioCargado;
    
    try {
      scenarioCargado = await _generarPreguntaConIA(esRemediacion: esRemediacion);
    } catch (e) {
      debugPrint("Fallo de conexión o red con Gemini: $e");
    }

    if (scenarioCargado == null) {
      debugPrint("Usando banco local (TIPOS_ESCENARIOS) por falta de conexión a internet.");
      scenarioCargado = _obtenerEscenarioDeBancoLocal();

      if (scenarioCargado == null && _selectedRole != null) {
        scenarioCargado = await DatabaseHelper.instance.getRandomScenarioByRoleAndLevel(_selectedRole!, _currentNivel);
        scenarioCargado = Map<String, dynamic>.from(scenarioCargado);
      }
    }

    scenarioCargado ??= {
      'title': 'Anomalía en el Sistema de Ventilación',
      'description': 'Se reporta una acumulación inusual de monóxido de carbono (CO) en la galería principal del nivel $_currentNivel. ¿Cuál es el protocolo de acción inmediata recomendado?',
      'option_a': 'Evacuar inmediatamente al personal hacia la zona de refugio o superficie y notificar al centro de control.',
      'option_b': 'Continuar con las labores de perforación usando la protección respiratoria básica.',
      'option_c': 'Aumentar la velocidad del ventilador secundario manualmente sin autorización técnica.',
      'correct_option': 0,
      'feedback': 'Ante la presencia de gases nocivos que superen los límites permisibles, la evacuación y el aviso inmediato son obligatorios.'
    };

    if (esRemediacion && !(scenarioCargado['title'] as String).startsWith("REMEDIACIÓN:")) {
      scenarioCargado['title'] = "REMEDIACIÓN: ${scenarioCargado['title']}";
    }

    String titulo = scenarioCargado['title'] ?? 'Caso Evaluativo';
    while (_preguntasRealizadas.contains(titulo)) {
      titulo = "$titulo (${_preguntasRealizadas.length + 1})";
      scenarioCargado['title'] = titulo;
    }
    _preguntasRealizadas.add(titulo);

    setState(() {
      _currentScenario = scenarioCargado;
      _isLoading = false;
    });

    _hablarTexto("${_currentScenario!['title']}. ${_currentScenario!['description']}");
  }

  Future<String> _obtenerRetroalimentacionBot({
    required String opcionSeleccionada,
    required String opcionCorrecta,
  }) async {
    try {
      return await GeminiService.getFeedback(
        role: _selectedRole ?? 'Jefe de Minas',
        nivel: _currentNivel,
        tituloCaso: _currentScenario?['title'] ?? 'Caso Práctico',
        opcionSeleccionada: opcionSeleccionada,
        opcionCorrecta: opcionCorrecta,
        feedbackLocal: _currentScenario?['feedback'] as String?,
      ).timeout(const Duration(seconds: 5));
    } catch (e) {
      return _currentScenario?['feedback'] as String? ?? 'Revisa las directrices de seguridad minera.';
    }
  }

  int _calcularNotaGlobal() {
    if (_puntajesPorRol.isEmpty) return 0;
    int sumaNotas = _puntajesPorRol.values.reduce((a, b) => a + b);
    double promedio = sumaNotas / _puntajesPorRol.length;
    return promedio.round().clamp(0, 50);
  }

  void _seleccionarOpcion(int index) async {
    if (_currentScenario == null || _isProcessing) return;

    setState(() {
      _isProcessing = true;
      _totalIntentosAcumulados++;
    });

    _stopListening();

    final List<String> opciones = [
      _currentScenario!['option_a'] ?? '',
      _currentScenario!['option_b'] ?? '',
      _currentScenario!['option_c'] ?? '',
    ];

    final int correctOption = _currentScenario!['correct_option'] ?? 0;
    final bool esCorrecto = (index == correctOption);

    if (esCorrecto) {
      _respuestasCorrectasRol++;

      await DatabaseHelper.instance.guardarIntento(
        unidad: 'Simulacro Crisis - $_selectedRole',
        titulo: _currentScenario?['title'] ?? 'Caso Práctico',
        nivel: _currentNivel,
        calificacion: 10,
      );

      bool esUltimoNivel = _currentNivel >= 5;

      if (esUltimoNivel) {
        int puntajeRol = (50 - (_totalFallosAcumulados * 2)).clamp(10, 50);
        _puntajesPorRol[_selectedRole!] = puntajeRol;
      }

      _mostrarBotTutorDialog(
        esCorrecto: true,
        tituloModal: '¡RESPUESTA CORRECTA!',
        mensajeBot: esUltimoNivel
            ? "🎉 ¡Felicidades! Has completado exitosamente los 5 niveles para $_selectedRole.\nEste rol ha sido COMPLETADO."
            : "${_currentScenario!['feedback']}\n\n🎉 ¡Avanzas al Nivel ${_currentNivel + 1}!",
        onContinuar: () {
          Navigator.pop(context);
          setState(() => _isProcessing = false);
          if (!esUltimoNivel) {
            setState(() {
              _currentNivel++;
              _intentosRestantes = 2;
            });
            _cargarEscenario(esRemediacion: false);
          } else {
            _bloquearRolActualYReiniciar();
          }
        },
      );
    } else {
      setState(() {
        _isLoading = true;
        _intentosRestantes--;
        _totalFallosAcumulados++;
      });

      await DatabaseHelper.instance.guardarIntento(
        unidad: 'Simulacro Crisis - $_selectedRole',
        titulo: _currentScenario?['title'] ?? 'Caso Práctico',
        nivel: _currentNivel,
        calificacion: 0,
      );

      String feedbackBot = await _obtenerRetroalimentacionBot(
        opcionSeleccionada: opciones[index],
        opcionCorrecta: opciones[correctOption],
      );

      setState(() => _isLoading = false);

      bool rolBloqueado = _intentosRestantes <= 0;

      _mostrarBotTutorDialog(
        esCorrecto: false,
        tituloModal: !rolBloqueado ? '¡RESPUESTA INCORRECTA!' : '¡ROL BLOQUEADO!',
        mensajeBot: !rolBloqueado
            ? "$feedbackBot\n\n⚠️ Te queda $_intentosRestantes intento. Pasarás a la PREGUNTA DE REMEDIACIÓN."
            : "$feedbackBot\n\n❌ Has agotado tus intentos. El rol $_selectedRole queda BLOQUEADO. Se registraron tus $_respuestasCorrectasRol respuesta(s) correcta(s).",
        onContinuar: () {
          Navigator.pop(context);
          setState(() => _isProcessing = false);
          if (!rolBloqueado) {
            _cargarEscenario(esRemediacion: true);
          } else {
            int puntajeParcial = (_respuestasCorrectasRol * 10).clamp(0, 50);
            _puntajesPorRol[_selectedRole!] = puntajeParcial;
            _bloquearRolActualYReiniciar();
          }
        },
      );
    }
  }

  void _escucharRespuesta() async {
    if (_isProcessing) return;

    if (_isListening) {
      _stopListening();
      return;
    }

    await _flutterTts.stop();

    bool disponible = _speechInitialized;
    if (!disponible) {
      disponible = await _speech.initialize(
        onError: (val) {
          if (mounted) setState(() => _isListening = false);
        },
        onStatus: (val) {
          if (val == 'done' || val == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
      );
      _speechInitialized = disponible;
    }

    if (disponible) {
      setState(() {
        _isListening = true;
        _lastRecognizedWords = "";
      });

      await _speech.listen(
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 3),
        onResult: (result) {
          String texto = result.recognizedWords.toLowerCase().trim();
          setState(() {
            _lastRecognizedWords = result.recognizedWords;
          });

          if (texto.contains("opcion a") || texto.contains("opción a") || texto.contains("la a") || texto == "a") {
            _stopListening();
            _seleccionarOpcion(0);
          } else if (texto.contains("opcion b") || texto.contains("opción b") || texto.contains("la b") || texto == "b") {
            _stopListening();
            _seleccionarOpcion(1);
          } else if (texto.contains("opcion c") || texto.contains("opción c") || texto.contains("la c") || texto == "c") {
            _stopListening();
            _seleccionarOpcion(2);
          }
        },
      );
    }
  }

  void _stopListening() {
    _speech.stop();
    if (mounted) {
      setState(() => _isListening = false);
    }
  }

  void _bloquearRolActualYReiniciar() {
    setState(() {
      if (_selectedRole != null) {
        _rolesBloqueados.add(_selectedRole!);
      }
      _currentScenario = null;
      _evaluacionIniciada = false;
      _intentosRestantes = 2;
      _currentNivel = 1;
      _respuestasCorrectasRol = 0;

      final rolesDisponibles = _roles.where((r) => !_rolesBloqueados.contains(r)).toList();
      if (rolesDisponibles.isNotEmpty) {
        _selectedRole = null;
      }
    });

    if (_rolesBloqueados.length == _roles.length) {
      _mostrarFinSimulacro();
    }
  }

  void _mostrarFinSimulacro() {
    int notaFinalGlobal = _calcularNotaGlobal();

    debugPrint("--- ESTADÍSTICAS GLOBALES PARA PDF ---");
    debugPrint("Roles evaluados: ${_rolesBloqueados.length} / ${_roles.length}");
    debugPrint("Total intentos: $_totalIntentosAcumulados");
    debugPrint("Total fallos: $_totalFallosAcumulados");
    debugPrint("Nota global final: $notaFinalGlobal");

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF16222F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('EVALUACIÓN FINALIZADA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(
          'Has evaluado todos los roles disponibles.\n\n'
          '• Roles Calificados: ${_rolesBloqueados.length} / ${_roles.length}\n'
          '• Total Fallos: $_totalFallosAcumulados\n'
          '• NOTA GLOBAL FINAL: $notaFinalGlobal / 50 pts\n\n'
          '*(Los datos han sido guardados para adjuntarse en el reporte PDF general)*',
          style: const TextStyle(color: Colors.white70, height: 1.4, fontSize: 14),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amberAccent,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('FINALIZAR Y SALIR', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _iniciarEvaluacionValidada() {
    if (_selectedRole == null) {
      _hablarTexto("¡Atención! Por favor, selecciona un rol del menú superior antes de continuar.");

      showDialog(
        context: context,
        builder: (context) {
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF16222F),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.amberAccent, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amberAccent.withValues(alpha: 0.25),
                    blurRadius: 25,
                    spreadRadius: 2,
                  )
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 75,
                    height: 75,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.amberAccent, width: 2.5),
                      image: const DecorationImage(
                        image: AssetImage('assets/images/assistant/avatar_idle.png'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    '¡SELECCIONA UN ROL!',
                    style: TextStyle(
                      color: Colors.amberAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      letterSpacing: 0.8,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Para poder iniciar el simulacro, debes elegir primero un rol técnico en el menú desplegable superior (Supervisor HSEQ, Jefe de Minas, etc.).',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amberAccent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        _flutterTts.stop();
                        Navigator.pop(context);
                      },
                      child: const Text(
                        'ENTENDIDO',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
      return;
    }

    setState(() {
      _evaluacionIniciada = true;
      _respuestasCorrectasRol = 0;
    });
    _cargarEscenario(esRemediacion: false);
  }

  void _mostrarBotTutorDialog({
    required bool esCorrecto,
    required String tituloModal,
    required String mensajeBot,
    required VoidCallback onContinuar,
  }) {
    _hablarTexto("$tituloModal. $mensajeBot");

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
              border: Border.all(color: esCorrecto ? const Color(0xFF00E676) : Colors.redAccent, width: 2),
              boxShadow: [
                BoxShadow(
                  color: (esCorrecto ? const Color(0xFF00E676) : Colors.redAccent).withValues(alpha: 0.2),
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
                    border: Border.all(color: esCorrecto ? const Color(0xFF00E676) : Colors.redAccent, width: 2.5),
                    image: const DecorationImage(
                      image: AssetImage('assets/images/assistant/avatar_idle.png'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  tituloModal,
                  style: TextStyle(
                    color: esCorrecto ? const Color(0xFF00E676) : Colors.redAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      mensajeBot,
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
                      backgroundColor: Colors.amberAccent,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: onContinuar,
                    child: const Text('CONTINUAR', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF16222F).withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.6), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.amberAccent.withValues(alpha: 0.2),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 75,
            height: 75,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.amberAccent, width: 2.5),
              image: const DecorationImage(
                image: AssetImage('assets/images/assistant/avatar_idle.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              color: Colors.amberAccent,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'CARGANDO CASO DE EVALUACIÓN...',
            style: TextStyle(
              color: Colors.amberAccent,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'El Profe Teo está redactando el caso para ${_selectedRole ?? 'tu rol'}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderSelectionCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16222F).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 10,
            offset: Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.amberAccent, width: 2),
                  image: const DecorationImage(
                    image: AssetImage('assets/images/assistant/avatar_idle.png'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _evaluacionIniciada
                          ? 'TE ENCUENTRAS EN EL NIVEL $_currentNivel / 5'
                          : 'CONFIGURACIÓN DE EVALUACIÓN',
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _evaluacionIniciada
                          ? 'Rol: ${_selectedRole ?? ""}'
                          : 'Selecciona tu rol técnico a evaluar:',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          // Mensaje integrado de instrucciones cuando la evaluación ya inició
          if (_evaluacionIniciada) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.3)),
              ),
              child: Text(
                'Estás evaluando el rol de ${_selectedRole ?? ""}. Analiza el caso y responde.',
                style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.2),
              ),
            ),
          ],

          const SizedBox(height: 12),

          DropdownButtonHideUnderline(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white24),
              ),
              child: DropdownButton<String>(
                value: _selectedRole,
                hint: const Text(
                  '-- Selecciona un rol técnico --',
                  style: TextStyle(color: Colors.amberAccent, fontSize: 13, fontWeight: FontWeight.bold),
                ),
                isExpanded: true,
                dropdownColor: const Color(0xFF16222F),
                items: _roles.map((r) {
                  bool estaBloqueado = _rolesBloqueados.contains(r);
                  return DropdownMenuItem(
                    value: r,
                    enabled: !estaBloqueado,
                    child: Text(
                      estaBloqueado ? '$r (COMPLETADO / BLOQUEADO)' : r,
                      style: TextStyle(
                        color: estaBloqueado ? Colors.white30 : Colors.white,
                        fontWeight: estaBloqueado ? FontWeight.normal : FontWeight.bold,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: _evaluacionIniciada ? null : (newRole) {
                  if (newRole != null && !_rolesBloqueados.contains(newRole)) {
                    setState(() {
                      _selectedRole = newRole;
                      _currentNivel = 1;
                      _intentosRestantes = 2;
                      _currentScenario = null;
                    });
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPantallaInicialEvaluacion() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF16222F).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF00E676).withValues(alpha: 0.6), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E676).withValues(alpha: 0.1),
            blurRadius: 15,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 85,
            height: 85,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF00E676), width: 3),
              image: const DecorationImage(
                image: AssetImage('assets/images/assistant/avatar_idle.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '¡BIENVENIDO AL SIMULACRO DE CRISIS!',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: const Text(
              '¡Hola! Te encuentras en el Módulo de Evaluación de Crisis Mineras.\n\n'
              '• Asegúrate de escoger únicamente tu ROL técnico en el menú superior; la IA generará los escenarios de forma dinámica sin repetirlos.\n'
              '• Cada rol consta de 5 niveles progresivos de dificultad.\n'
              '• Cuentas con máximo 2 intentos por rol antes de quedar bloqueado.\n'
              '• Puedes seleccionar tu respuesta tocando la pantalla o dictando tu voz ("Opción A", "Opción B", "Opción C").',
              style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.45),
              textAlign: TextAlign.start,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E676),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('INICIAR EVALUACIÓN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              onPressed: _iniciarEvaluacionValidada,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioCard() {
    final scenario = _currentScenario!;
    final List<String> options = [
      scenario['option_a'] ?? '',
      scenario['option_b'] ?? '',
      scenario['option_c'] ?? '',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isRemediation)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Colors.orangeAccent.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orangeAccent),
            ),
            child: const Text(
              'MODO REMEDIACIÓN',
              style: TextStyle(color: Colors.orangeAccent, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        Text(
          scenario['title'] ?? '',
          style: const TextStyle(color: Colors.amberAccent, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          scenario['description'] ?? '',
          style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.3),
        ),
        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF16222F).withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isListening ? Colors.redAccent : Colors.amberAccent.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: _escucharRespuesta,
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: _isListening ? Colors.redAccent : Colors.amberAccent,
                  child: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isListening
                          ? 'Escuchando... Di "OPCIÓN A", "OPCIÓN B" u "OPCIÓN C"'
                          : 'Toca para activar micrófono y responder con tu voz',
                      style: TextStyle(
                        color: _isListening ? Colors.redAccent : Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (_lastRecognizedWords.isNotEmpty)
                      Text(
                        'Escuchado: "$_lastRecognizedWords"',
                        style: const TextStyle(color: Colors.amberAccent, fontSize: 11, fontStyle: FontStyle.italic),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        ...List.generate(options.length, (index) {
          return FloatingAnswerCard(
            texto: '${String.fromCharCode(65 + index)}) ${options[index]}',
            isSelected: false,
            onTap: () => _seleccionarOpcion(index),
          );
        }),
      ],
    );
  }

  Widget _buildStartPrompt() {
    bool todosBloqueados = _rolesBloqueados.length == _roles.length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF16222F).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            todosBloqueados ? 'TODOS LOS ROLES EVALUADOS' : 'Rol: ${_selectedRole ?? "Sin seleccionar"} - Nivel $_currentNivel',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (!todosBloqueados)
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amberAccent, foregroundColor: Colors.black),
              onPressed: () => _cargarEscenario(esRemediacion: false),
              child: const Text('CONTINUAR CON EL ROL', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _flutterTts.stop();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFF0D131A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16222F).withValues(alpha: 0.9),
        elevation: 0,
        title: const Text(
          'SIMULACRO DE CRISIS',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/simulacro_crisis2.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(color: const Color(0xFF0D131A)),
            ),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withValues(alpha: 0.80)),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildHeaderSelectionCard(),
                            const SizedBox(height: 16),
                            if (!_evaluacionIniciada)
                              _buildPantallaInicialEvaluacion()
                            else if (_isLoading)
                              _buildLoadingCard()
                            else if (_currentScenario == null)
                              _buildStartPrompt()
                            else
                              _buildScenarioCard(),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}