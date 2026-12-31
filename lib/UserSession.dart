class UserSession {
  // Identificación del usuario y tipo de acceso
  static String userName = "Estudiante";
  static String userType = "ESTUDIANTE"; // "DOCENTE" o "ESTUDIANTE"
  static DateTime? horaInicio;

  /// Inicializa la sesión para un nuevo usuario que ingresa al sistema
  static void clearForNewUser(
    String nombre, {
    String tipoUsuario = "ESTUDIANTE",
  }) {
    userName = nombre.isNotEmpty ? nombre : "Estudiante";
    userType = tipoUsuario;
    horaInicio = DateTime.now();
  }

  /// Carga datos en memoria de una sesión activa/existente
  static void loadExistingUser({
    required String nombre,
    required String tipoUsuario,
  }) {
    userName = nombre;
    userType = tipoUsuario;
    horaInicio ??= DateTime.now();
  }

  /// Cierra o reinicia los datos de la sesión actual
  static void logout() {
    userName = "Estudiante";
    userType = "ESTUDIANTE";
    horaInicio = null;
  }
}