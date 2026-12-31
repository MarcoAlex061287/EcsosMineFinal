import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:EcsosMine/MainMenuScreen.dart';
import 'package:EcsosMine/screens/dashboard_teacher.dart';
import 'package:EcsosMine/UserSession.dart';

/// Pantalla de Login inmersiva con efecto Glassmorphism y Control de Seguridad por PIN.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  
  bool _isLoading = false;
  String? _errorMessage;

  // PINs de seguridad para el control de acceso
  static const String PIN_DOCENTE = "9988";
  static const String PIN_ESTUDIANTE = "1234";

  /// Método para procesar y validar el ingreso de credenciales y PIN
  void _handleLogin() {
    setState(() => _errorMessage = null);

    if (_formKey.currentState!.validate()) {
      final String nombreIngresado = _userController.text.trim();
      final String pinIngresado = _pinController.text.trim();

      // 1. Validar si el PIN corresponde a Docente o Estudiante
      if (pinIngresado != PIN_DOCENTE && pinIngresado != PIN_ESTUDIANTE) {
        setState(() {
          _errorMessage = 'PIN de seguridad incorrecto';
        });
        return;
      }

      setState(() {
        _isLoading = true;
      });

      // 2. REINICIO / INICIALIZACIÓN DE SESIÓN Y DATOS SEGÚN EL ROL
      if (pinIngresado == PIN_DOCENTE) {
        // Limpia y establece la sesión como Docente
        UserSession.clearForNewUser(
          nombreIngresado, 
          tipoUsuario: "DOCENTE",
        );

        Timer(const Duration(seconds: 1), () {
          if (!mounted) return;
          setState(() => _isLoading = false);

          // Redirige a la pantalla del Docente
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const TeacherDashboardScreen(),
            ),
          );
        });
      } else {
        // --- REINICIO ESTRICTO PARA ESTUDIANTE ---
        // Al llamar a clearForNewUser, se borran en memoria los puntajes, intentos
        // y registros anteriores de los 3 módulos, empezando completamente en cero para el nuevo alumno.
        UserSession.clearForNewUser(
          nombreIngresado, 
          tipoUsuario: "ESTUDIANTE",
        );

        Timer(const Duration(seconds: 1), () {
          if (!mounted) return;
          setState(() => _isLoading = false);

          // Redirige al Menú Principal del Estudiante con la sesión limpia y en ceros
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => MainMenuScreen(
                username: nombreIngresado,
              ),
            ),
          );
        });
      }
    }
  }

  @override
  void dispose() {
    _userController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Imagen de fondo local de la mina
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/portada.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Capa de contraste con degradado de colores negros profundos
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.85),
                  Colors.black.withValues(alpha: 0.4),
                  Colors.black.withValues(alpha: 0.9),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Cabecera gráfica principal
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.construction_rounded,
                              size: 48, color: Color(0xFFFF823A)),
                          SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "ECSOS Mine",
                                style: TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 2,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                "FUNDAMENTOS DE MINERIA I",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF38BDF8),
                                  letterSpacing: 3,
                                ),
                              ),
                            ],
                          )
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Badges identificativos de RA e IA
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF823A)
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: const Color(0xFFFF823A), width: 1),
                            ),
                            child: const Text(
                              "RA",
                              style: TextStyle(
                                  color: Color(0xFFFF823A),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8.0),
                            child: Text("+",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF38BDF8)
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: const Color(0xFF38BDF8), width: 1),
                            ),
                            child: const Text(
                              "IA",
                              style: TextStyle(
                                  color: Color(0xFF38BDF8),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 35),

                      // Tarjeta Glassmorphic con los campos de entrada
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                          child: Container(
                            padding: const EdgeInsets.all(28.0),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  width: 1.5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Acceso al Sistema",
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Alerta de error en caso de PIN incorrecto
                                if (_errorMessage != null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.redAccent.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.redAccent),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.error_outline,
                                            color: Colors.redAccent, size: 20),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _errorMessage!,
                                            style: const TextStyle(
                                                color: Colors.redAccent,
                                                fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],

                                // Campo de Nombre y Apellido
                                TextFormField(
                                  controller: _userController,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 16),
                                  decoration: InputDecoration(
                                    prefixIcon: const Icon(Icons.person_outline,
                                        color: Color(0xFF38BDF8)),
                                    hintText: "Nombre y Apellido",
                                    hintStyle: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.5)),
                                    filled: true,
                                    fillColor:
                                        Colors.black.withValues(alpha: 0.5),
                                    contentPadding: const EdgeInsets.symmetric(
                                        vertical: 16),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                          color: Colors.white
                                              .withValues(alpha: 0.2)),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                          color: Colors.white
                                              .withValues(alpha: 0.2)),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                          color: Color(0xFFFF823A), width: 1.5),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'El nombre de usuario es requerido';
                                    }
                                    final partes =
                                        value.trim().split(RegExp(r'\s+'));
                                    if (partes.length < 2) {
                                      return 'Debe ingresar su Nombre y Apellido';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Campo para PIN de Seguridad
                                TextFormField(
                                  controller: _pinController,
                                  obscureText: true,
                                  maxLength: 4,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(
                                      color: Color(0xFFFF823A),
                                      fontSize: 18,
                                      letterSpacing: 6),
                                  decoration: InputDecoration(
                                    counterText: '',
                                    prefixIcon: const Icon(Icons.lock_outline,
                                        color: Color(0xFFFF823A)),
                                    hintText: "****",
                                    hintStyle: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.3),
                                        letterSpacing: 6),
                                    filled: true,
                                    fillColor:
                                        Colors.black.withValues(alpha: 0.5),
                                    contentPadding: const EdgeInsets.symmetric(
                                        vertical: 16),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                          color: Colors.white
                                              .withValues(alpha: 0.2)),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                          color: Colors.white
                                              .withValues(alpha: 0.2)),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                          color: Color(0xFFFF823A), width: 1.5),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Ingrese su PIN de seguridad';
                                    }
                                    if (value.trim().length < 4) {
                                      return 'El PIN debe ser de 4 dígitos';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 24),

                                // Botón de Ingreso
                                SizedBox(
                                  width: double.infinity,
                                  height: 55,
                                  child: ElevatedButton(
                                    onPressed:
                                        _isLoading ? null : _handleLogin,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFFF823A),
                                      foregroundColor: Colors.white,
                                      elevation: 8,
                                      shadowColor: const Color(0xFFFF823A)
                                          .withValues(alpha: 0.5),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: _isLoading
                                        ? const CircularProgressIndicator(
                                            color: Colors.white)
                                        : const Text(
                                            "INGRESAR",
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 1.5,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        "Estación de Entrenamiento Virtual ISTS",
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.4),
                            fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}