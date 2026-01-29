import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class HistorialInformesPdfGenerator {
  static Future<void> generateAndSharePDF({
    required BuildContext context,
    required List<QueryDocumentSnapshot> informes,
    required Map<String, dynamic> bienData,
    required String titulo,
    required String tipo,
  }) async {
    try {
      if (bienData.isEmpty) {
        throw Exception('No hay datos del bien disponibles');
      }

      if (informes.isEmpty) {
        throw Exception('No hay informes disponibles para generar el PDF');
      }

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preparando PDF...')),
      );

      final pdf = pw.Document();
      final font = pw.Font.courier();
      final boldFont = pw.Font.courierBold();

      late final pw.MemoryImage logoImage;
      try {
        final ByteData logoBytes =
            await rootBundle.load('assets/logo_negro.png');
        final Uint8List logoUint8List = logoBytes.buffer.asUint8List();
        logoImage = pw.MemoryImage(logoUint8List);
      } catch (e) {
        throw Exception('No se pudo cargar el logo');
      }

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.fromLTRB(
              3.0 * PdfPageFormat.cm,
              3.0 * PdfPageFormat.cm,
              4.0 * PdfPageFormat.cm,
              3.0 * PdfPageFormat.cm),
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Encabezado con Logo y QR
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Image(logoImage, width: 100),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.BarcodeWidget(
                        data: 'NISSI-${DateTime.now().millisecondsSinceEpoch}',
                        barcode: pw.Barcode.qrCode(),
                        width: 60,
                        height: 60,
                      ),
                      pw.Text(
                        'Fecha: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
                        style: pw.TextStyle(font: font, fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 10),

              // Título e información del bien
              pw.Center(
                child: pw.Text(
                  titulo.toUpperCase(),
                  style: pw.TextStyle(font: boldFont, fontSize: 20),
                ),
              ),

              pw.SizedBox(height: 10),

              // Información de la empresa
              pw.Text('Servicios Tecnicos e Inversiones Nissi C.A.',
                  style: pw.TextStyle(font: font, fontSize: 10)),
              pw.Text('RIF: J-41227279-9',
                  style: pw.TextStyle(font: font, fontSize: 10)),
              pw.Text('Dirección: Calle Deleite C/C 21 de Enero #85,',
                  style: pw.TextStyle(font: font, fontSize: 10)),
              pw.Text('Sector Centro, Valle de la Pascua, Edo Guárico.',
                  style: pw.TextStyle(font: font, fontSize: 10)),
              pw.Text('Teléfonos: 04142961833 - 04125005705',
                  style: pw.TextStyle(font: font, fontSize: 10)),

              pw.Divider(),

              // Información del bien
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(5)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Información del Bien:',
                        style: pw.TextStyle(font: boldFont, fontSize: 12)),
                    pw.SizedBox(height: 5),
                    pw.Text(
                        'Tipo: ${bienData['tipoBienNombre'] ?? 'No disponible'}',
                        style: pw.TextStyle(font: font, fontSize: 10)),
                    pw.Text('Serial: ${bienData['serial'] ?? 'No disponible'}',
                        style: pw.TextStyle(font: font, fontSize: 10)),
                    pw.Text(
                        'Descripción: ${bienData['descripcion'] ?? 'No disponible'}',
                        style: pw.TextStyle(font: font, fontSize: 10)),
                    pw.Text(
                        'Localidad: ${bienData['localidad'] ?? 'No disponible'}',
                        style: pw.TextStyle(font: font, fontSize: 10)),
                  ],
                ),
              ),

              pw.SizedBox(height: 10),

              // Lista de informes
              ...informes.map((informe) {
                final data = informe.data() as Map<String, dynamic>;
                final fechaServicio = (data['fechaServicio'] ??
                        data['fechaCreacion'] as Timestamp)
                    .toDate();

                return pw.Container(
                  width: double.infinity,
                  margin: const pw.EdgeInsets.only(bottom: 10),
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(5)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format(fechaServicio)}',
                        style: pw.TextStyle(font: boldFont, fontSize: 10),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Tipo de Servicio: ${data['tipoServicio']}',
                        style: pw.TextStyle(font: font, fontSize: 10),
                      ),
                      pw.Text(
                        'Descripción: ${data['descripcion']}',
                        style: pw.TextStyle(font: font, fontSize: 10),
                      ),
                      if (data['presupuestoId'] != null)
                        pw.Text(
                          'Presupuesto #${data['presupuestoId']}',
                          style: pw.TextStyle(font: font, fontSize: 10),
                        ),
                    ],
                  ),
                );
              }),

              pw.Spacer(),

              // Total de informes
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey200,
                      border: pw.Border.all(color: PdfColors.grey400),
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(5)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'Total de Informes: ${informes.length}',
                          style: pw.TextStyle(font: boldFont, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      // Páginas de anexos
      for (var informe in informes) {
        final data = informe.data() as Map<String, dynamic>;
        if (data['imagenes'] != null && (data['imagenes'] as List).isNotEmpty) {
          final List<pw.MemoryImage> images = [];
          for (var imageUrl in data['imagenes'] as List) {
            try {
              final image = await _loadNetworkImage(imageUrl.toString());
              if (image != null) {
                images.add(image);
              }
            } catch (e) {
              continue;
            }
          }

          if (images.isNotEmpty) {
            pdf.addPage(
              pw.Page(
                pageFormat: PdfPageFormat.letter,
                margin: const pw.EdgeInsets.all(1 * PdfPageFormat.cm),
                build: (context) => pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Título de la página de anexos
                    pw.Header(
                      level: 0,
                      child: pw.Text(
                        'Anexo - Imágenes del Informe',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    pw.SizedBox(height: 10),
                    // Información del informe
                    pw.Text(
                      'Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format((data['fechaServicio'] ?? data['fechaCreacion'] as Timestamp).toDate())}',
                      style: pw.TextStyle(font: font, fontSize: 12),
                    ),
                    pw.Text(
                      'Tipo de Servicio: ${data['tipoServicio']}',
                      style: pw.TextStyle(font: font, fontSize: 12),
                    ),
                    pw.SizedBox(height: 20),
                    // Grid de imágenes
                    pw.Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: images
                          .map((image) => pw.Container(
                                width: 250,
                                height: 250,
                                child: pw.Image(image, fit: pw.BoxFit.contain),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
            );
          }
        }
      }

      final bytes = await pdf.save();
      final tempDir = await getTemporaryDirectory();
      final file = File(
          '${tempDir.path}/historial_informes_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(bytes);

      if (!context.mounted) return;

      try {
        await Share.shareXFiles([XFile(file.path)], subject: titulo);
      } finally {
        await file.delete();
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al generar el PDF: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  static Future<pw.MemoryImage?> _loadNetworkImage(String imageUrl) async {
    try {
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode == 200) {
        return pw.MemoryImage(response.bodyBytes);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
