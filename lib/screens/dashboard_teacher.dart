import 'package:flutter/material.dart';
import 'package:EcsosMine/UserSession.dart';
import 'package:EcsosMine/LoginScreen.dart';
import 'package:EcsosMine/speech_service.dart';

class TeacherDashboardScreen extends StatefulWidget {
  const TeacherDashboardScreen({super.key});

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen>
    with SingleTickerProviderStateMixin {
  int _pasoTour = 0;
  bool _mostrarTour = true;

  // Instancias de los servicios
  final SpeechService _speechService = SpeechService();

  // Pasos del tour guiado por el Tutor Virtual
  final List<String> _pasosTutor = [
    "¡Hola, Profe! Bienvenido a tu Panel de Control. Presiona Siguiente para un recorrido rápido.",
    "En la pestaña EVALUACIONES Y PDFs se indica cómo compartir los reportes generados.",
    "Los reportes se generan y comparten por correo desde el menú principal.",
    "Este panel no conserva copias de los archivos enviados.",
    "La pestaña REGISTRO DE ENVÍOS informa que no se almacena historial en este dispositivo.",
    "¡Eso es todo! Ya estás listo para gestionar el rendimiento de tus estudiantes.",
  ];

  @override
  void initState() {
    super.initState();
    _reproducirTextoVoz(_pasosTutor[_pasoTour]);
  }

  /// Hace que el servicio de voz lea el texto actual
  Future<void> _reproducirTextoVoz(String texto) async {
    try {
      await _speechService.speak(texto);
    } catch (e) {
      debugPrint("Error al reproducir audio: $e");
    }
  }

  void _siguientePasoTour() {
    setState(() {
      if (_pasoTour < _pasosTutor.length - 1) {
        _pasoTour++;
        _reproducirTextoVoz(_pasosTutor[_pasoTour]);
      } else {
        _mostrarTour = false;
        _speechService.stop();
      }
    });
  }

  void _confirmarCerrarSesion() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: const Text(
            'Cerrar Sesión',
            style: TextStyle(
              color: Colors.amberAccent,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            '¿Desea cerrar sesión?',
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.white54),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(context).pop();
                _cerrarSesion();
              },
              child: const Text('Aceptar'),
            ),
          ],
        );
      },
    );
  }

  void _cerrarSesion() {
    _speechService.stop();
    UserSession.logout();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: Stack(
          children: [
            // 1. FONDO DE PANTALLA PRINCIPAL
            Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/pagina_principal.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Container(color: const Color(0xFF16222F).withValues(alpha: 0.85)),

            // 2. CONTENIDO PRINCIPAL CON SAFEAREA
            SafeArea(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(
                  title: const Text(
                    'PANEL DE CONTROL - DOCENTE',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                  backgroundColor: const Color(
                    0xFF16222F,
                  ).withValues(alpha: 0.9),
                  elevation: 0,
                  actions: [
                    IconButton(
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: Colors.redAccent,
                      ),
                      tooltip: 'Cerrar Sesión',
                      onPressed: _confirmarCerrarSesion,
                    ),
                  ],
                  bottom: const TabBar(
                    indicatorColor: Colors.amberAccent,
                    labelColor: Colors.amberAccent,
                    unselectedLabelColor: Colors.white60,
                    tabs: [
                      Tab(
                        icon: Icon(Icons.assessment),
                        text: 'EVALUACIONES Y PDFs',
                      ),
                      Tab(
                        icon: Icon(Icons.history),
                        text: 'REGISTRO DE ENVÍOS',
                      ),
                    ],
                  ),
                ),
                body: Column(
                  children: [
                    // 3. TUTOR VIRTUAL UBICADO ARRIBA
                    if (_mostrarTour)
                      Container(
                        padding: const EdgeInsets.all(12.0),
                        child: Card(
                          color: const Color(0xFF1E293B),
                          elevation: 8,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(
                              color: Colors.amberAccent,
                              width: 1,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: Image.asset(
                                        'assets/images/assistant/avatar_idle.png',
                                        width: 32,
                                        height: 32,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (
                                              context,
                                              error,
                                              stackTrace,
                                            ) => Container(
                                              width: 32,
                                              height: 32,
                                              decoration: const BoxDecoration(
                                                color: Colors.amberAccent,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.smart_toy,
                                                color: Colors.black,
                                                size: 18,
                                              ),
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Tutor Virtual (Paso ${_pasoTour + 1}/${_pasosTutor.length})',
                                        style: const TextStyle(
                                          color: Colors.amberAccent,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _pasosTutor[_pasoTour],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton(
                                      onPressed: () {
                                        setState(() {
                                          _mostrarTour = false;
                                          _speechService.stop();
                                        });
                                      },
                                      child: const Text(
                                        'Omitir Tour',
                                        style: TextStyle(
                                          color: Colors.white54,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.amberAccent,
                                        foregroundColor: Colors.black,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                      ),
                                      onPressed: _siguientePasoTour,
                                      child: Text(
                                        _pasoTour < _pasosTutor.length - 1
                                            ? 'Siguiente'
                                            : 'Finalizar',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // 4. CONTENIDO DE LAS PESTAÑAS
                    Expanded(
                      child: TabBarView(
                        children: [
                          _buildPestanaEvaluaciones(),
                          _buildPestanaLogsAuditoria(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 5. PESTAÑA: EVALUACIONES Y PDFs
  Widget _buildPestanaEvaluaciones() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Los reportes se generan y comparten por correo desde el menú principal. '
          'Este panel no conserva copias de los archivos enviados.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60),
        ),
      ),
    );
  }

  // 6. PESTAÑA: LOGS DE ENVÍO
  Widget _buildPestanaLogsAuditoria() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'El historial de envíos no se almacena en este dispositivo.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60),
        ),
      ),
    );
  }
}
