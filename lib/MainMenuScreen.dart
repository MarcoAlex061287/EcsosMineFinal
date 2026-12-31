import 'package:flutter/material.dart';
import 'package:EcsosMine/database/database_helper.dart';
import 'CrisisSimulator.dart';
import 'LoginScreen.dart';
import 'Gallery3DView.dart';
import 'Scenarios3DView.dart';
import 'package:EcsosMine/Pdf/pdf_report_service.dart';

class MainMenuScreen extends StatefulWidget {
  final String username;

  const MainMenuScreen({super.key, this.username = 'Marco Chicaiza'});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  int _totalIntentos = 0;
  int _totalFallos = 0;
  int _notaActual = 0;
  int _notaFinal = 0;

  @override
  void initState() {
    super.initState();
    _cargarDatosRendimiento();
  }

  Future<void> _cargarDatosRendimiento() async {
    final resumen = await DatabaseHelper.instance.obtenerResumenRendimiento();
    if (mounted) {
      setState(() {
        _totalIntentos = resumen['intentos'] ?? 0;
        _totalFallos = resumen['fallos'] ?? 0;
        _notaActual = resumen['notaActual'] ?? 0;
        _notaFinal = resumen['notaFinal'] ?? 0;
      });
    }
  }

  void _confirmarCerrarSesion() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF16222F),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Colors.amberAccent, width: 1),
          ),
          title: const Text(
            '¿DESEA CERRAR SESIÓN?',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
          content: const Text(
            'Saldrás de la plataforma y volverás a la pantalla de ingreso.',
            style: TextStyle(color: Colors.white70, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'CANCELAR',
                style: TextStyle(
                  color: Colors.white54,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              },
              child: const Text(
                'ACEPTAR',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D131A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16222F).withValues(alpha: 0.9),
        elevation: 0,
        title: const Text(
          'PÁGINA PRINCIPAL',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          // Botón para generar y compartir el reporte PDF por correo.
          IconButton(
            icon: const Icon(
              Icons.picture_as_pdf_rounded,
              color: Color(0xFF38BDF8),
            ),
            tooltip: 'Enviar reporte PDF',
            onPressed: () {
              PdfReportService.solicitarCorreoYEnviarPDF(
                context: context,
                username: widget.username,
                intentos: _totalIntentos,
                fallos: _totalFallos,
                notaActual: _notaActual.toDouble(),
                notaFinal: _notaFinal.toDouble(),
              );
            },
          ),
          // Botón de Cerrar Sesión
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            tooltip: 'Cerrar Sesión',
            onPressed: _confirmarCerrarSesion,
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/pagina_principal.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(color: const Color(0xFF0D131A));
              },
            ),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withValues(alpha: 0.85)),
          ),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: _cargarDatosRendimiento,
              color: Colors.amberAccent,
              backgroundColor: const Color(0xFF16222F),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBienvenidaTutorCard(widget.username),
                    const SizedBox(height: 28),
                    Row(
                      children: const [
                        Icon(
                          Icons.dashboard_customize_rounded,
                          color: Colors.amberAccent,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'MÓDULOS PRÁCTICOS',
                          style: TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildSimulatorBanner(),
                    const SizedBox(height: 20),
                    _buildGallery3DBanner(),
                    const SizedBox(height: 20),
                    _buildScenarios3DBanner(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBienvenidaTutorCard(String nombreCompleto) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF16222F).withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF00E676).withValues(alpha: 0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E676).withValues(alpha: 0.08),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF00E676), width: 2.5),
              image: const DecorationImage(
                image: AssetImage('assets/images/assistant/avatar_idle.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(
                      Icons.verified_user_rounded,
                      color: Color(0xFF00E676),
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'TUTOR VIRTUAL DE MINERÍA',
                      style: TextStyle(
                        color: Color(0xFF00E676),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '¡Hola, $nombreCompleto!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Te doy la bienvenida a la plataforma. Selecciona un módulo para iniciar tu entrenamiento interactivo.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimulatorBanner() {
    const Color primaryColor = Color(0xFFFF823A);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF16222F).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.6),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.5),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: primaryColor,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'MÓDULO EVALUATIVO (3.5 PTS)',
                          style: TextStyle(
                            color: primaryColor,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Simulador de Crisis',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Enfrenta situaciones de emergencia en tiempo real, toma decisiones rápidas y demuestra tus conocimientos en seguridad minera.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.play_circle_fill_rounded, size: 22),
                label: const Text(
                  'INGRESAR AL SIMULADOR',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CrisisSimulator(),
                    ),
                  );
                  _cargarDatosRendimiento();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGallery3DBanner() {
    const Color emeraldColor = Color(0xFF10B981);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF16222F).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: emeraldColor.withValues(alpha: 0.6),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: emeraldColor.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: emeraldColor.withValues(alpha: 0.5),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.view_in_ar_rounded,
                    color: emeraldColor,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: emeraldColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'MÓDULO INTERACTIVO (3.5 PTS)',
                          style: TextStyle(
                            color: emeraldColor,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Galería 3D Interactiva',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Inspecciona modelos 3D detallados en 360°, explora maquinaria e infraestructuras mineras con asistencia guiada por voz.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: emeraldColor,
                  foregroundColor: Colors.black,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.explore_rounded, size: 22),
                label: const Text(
                  'ABRIR GALERÍA 3D',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const Gallery3DView(),
                    ),
                  );
                  _cargarDatosRendimiento();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScenarios3DBanner() {
    const Color cyanColor = Color(0xFF00E5FF);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF16222F).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cyanColor.withValues(alpha: 0.6), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cyanColor.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: cyanColor.withValues(alpha: 0.5),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.layers_rounded,
                    color: cyanColor,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: cyanColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'MÓDULO VIRTUAL (3.0 PTS)',
                          style: TextStyle(
                            color: cyanColor,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Escenarios 3D',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Recorre entornos mineros simulados a escala real, analiza distribuciones subterráneas y practica protocolos espaciales.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: cyanColor,
                  foregroundColor: Colors.black,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.alt_route_rounded, size: 22),
                label: const Text(
                  'ABRIR ESCENARIOS 3D',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const Scenarios3DView(),
                    ),
                  );
                  _cargarDatosRendimiento();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
