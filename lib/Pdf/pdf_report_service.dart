import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:path_provider/path_provider.dart';

class PdfReportService {
  /// Muestra el diálogo para ingresar nombre, correo remitente y correo destino,
  /// genera el PDF y abre la app de correo del dispositivo con el adjunto.
  static Future<void> solicitarCorreoYEnviarPDF({
    required BuildContext context,
    required String username,
    required int intentos,
    required int fallos,
    required double notaActual,
    required double notaFinal,
  }) async {
    final TextEditingController nombreController = TextEditingController(text: username);
    final TextEditingController correoEmisorController = TextEditingController();
    final TextEditingController correoDestinoController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    // 1. Ventana flotante (AlertDialog) para ingresar los datos
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF16222F),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF38BDF8), width: 1),
          ),
          title: const Text(
            'ENVIAR REPORTE PDF',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Ingresa tus datos y el correo del docente para enviar el reporte de rendimiento:',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  // Campo 1: Nombre de quien envía
                  TextFormField(
                    controller: nombreController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: _inputDecoration('Tu nombre y apellido', Icons.person_outline),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Por favor ingresa tu nombre';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  // Campo 2: Correo de quien envía (recibirá copia)
                  TextFormField(
                    controller: correoEmisorController,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: _inputDecoration('Tu correo (Remitente)', Icons.alternate_email),
                    validator: _validarCorreo,
                  ),
                  const SizedBox(height: 12),

                  // Campo 3: Correo destinatario (Docente)
                  TextFormField(
                    controller: correoDestinoController,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: _inputDecoration('Correo del docente', Icons.email_rounded),
                    validator: _validarCorreo,
                  ),
                ],
              ),
            ),
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'CANCELAR',
                style: TextStyle(color: Colors.white54, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF38BDF8),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text(
                'ENVIAR',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
            ),
          ],
        );
      },
    );

    if (confirmar != true) return;

    final String nombreEnviado = nombreController.text.trim();
    final String correoEnviado = correoEmisorController.text.trim();
    final String correoDestino = correoDestinoController.text.trim();

    // 2. Generar y abrir app de correo con el PDF adjunto
    try {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Generando el reporte en PDF...'),
          backgroundColor: Color(0xFF38BDF8),
          duration: Duration(seconds: 2),
        ),
      );

      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context pwContext) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(24),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Encabezado
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'ECSOS MINE - IST SUPERARSE',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.orange900,
                        ),
                      ),
                      pw.Text(
                        'Reporte Oficial de Evaluación',
                        style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                  pw.Divider(thickness: 1.5, color: PdfColors.orange800),
                  pw.SizedBox(height: 16),

                  // Datos del estudiante / remitente
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey200,
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'ESTUDIANTE: $nombreEnviado',
                          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'CORREO: $correoEnviado',
                          style: const pw.TextStyle(fontSize: 11),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'MATERIA: FUNDAMENTOS DE MINERÍA I',
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 20),

                  // Tabla de Resultados
                  pw.Text(
                    'Resumen de Desempeño',
                    style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Table.fromTextArray(
                    headerStyle: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                    headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
                    cellHeight: 28,
                    cellAlignment: pw.Alignment.centerLeft,
                    headers: ['Métrica', 'Resultado'],
                    data: [
                      ['Intentos Realizados', '$intentos'],
                      ['Total de Fallos', '$fallos'],
                      ['Nota Actual', '$notaActual / 100'],
                      ['Nota Final Alcanzada', '$notaFinal / 100'],
                    ],
                  ),
                  pw.Spacer(),

                  // Pie de página
                  pw.Divider(color: PdfColors.grey400),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Plataforma Virtual ECSOS Mine', style: const pw.TextStyle(fontSize: 10)),
                      pw.Text(
                        'Fecha: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );

      // Guardar archivo temporal y enviarlo por correo
      final pdfBytes = await pdf.save();
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/Reporte_${nombreEnviado.replaceAll(' ', '_')}.pdf');
      await file.writeAsBytes(pdfBytes);

      final Email email = Email(
        body: 'Estimado docente,\n\nSe adjunta el reporte oficial de rendimiento correspondiente a $nombreEnviado ($correoEnviado) para la asignatura de FUNDAMENTOS DE MINERÍA I.',
        subject: 'Reporte de Calificación: $nombreEnviado - FUNDAMENTOS DE MINERÍA I',
        recipients: [correoDestino],
        cc: [correoEnviado], // Copia automática para quien envía
        attachmentPaths: [file.path],
        isHTML: false,
      );

      await FlutterEmailSender.send(email);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo abrir la app de correo: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  static String? _validarCorreo(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Por favor ingresa un correo';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Ingresa un correo válido';
    }
    return null;
  }

  static InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white60, fontSize: 12),
      prefixIcon: Icon(icon, color: const Color(0xFF38BDF8), size: 20),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.white24),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF38BDF8)),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }
}