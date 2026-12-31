import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class StorageService {
  // Reemplaza con tus credenciales de Cloudinary
  static const String _cloudName = "TU_CLOUD_NAME";
  static const String _uploadPreset = "TU_UPLOAD_PRESET";

  /// Sube un archivo PDF local y devuelve la URL pública para guardarla en Firestore
  static Future<String?> subirPdfGratis(File pdfFile) async {
    final url = Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/raw/upload');

    try {
      var request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = _uploadPreset
        ..files.add(await http.MultipartFile.fromPath('file', pdfFile.path));

      var response = await request.send();

      if (response.statusCode == 200) {
        var responseData = await response.stream.toBytes();
        var responseString = String.fromCharCodes(responseData);
        var jsonMap = jsonDecode(responseString);
        return jsonMap['secure_url']; // URL pública directa al PDF
      } else {
        print("Error en Cloudinary: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      print("Error al subir archivo: $e");
      return null;
    }
  }
}