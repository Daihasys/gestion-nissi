import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class BienesPdfGenerator {
  static Future<void> generateAndSharePDF({
    required BuildContext context,
    required List<dynamic> bienes,
    required String titulo,
    required String tipo,
  }) async {
    try {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preparando PDF...')),
      );

      final pdf = pw.Document();
      final font = pw.Font.courier();
      final boldFont = pw.Font.courierBold();

      final ByteData logoBytes = await rootBundle.load('assets/logo_negro.png');
      final Uint8List logoUint8List = logoBytes.buffer.asUint8List();
      final logoImage = pw.MemoryImage(logoUint8List);

      final qrData = 'Tipo: $titulo\n'
          'Fecha: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}\n'
          'Total Bienes: ${bienes.length}';

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.letter,
          margin: pw.EdgeInsets.all(2.5 * PdfPageFormat.cm),
          build: (context) {
            // Encabezado con Logo y QR
            final header = pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Image(logoImage, width: 100),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.BarcodeWidget(
                      data: qrData,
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
            );

            // Título
            final title = pw.Center(
              child: pw.Text(
                titulo.toUpperCase(),
                style: pw.TextStyle(font: boldFont, fontSize: 20),
              ),
            );

            // Información de la empresa
            final companyInfo = pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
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
              ],
            );

            // Lista de bienes en dos columnas
            final bienesWidgets = pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Primera columna
                pw.Container(
                  margin: const pw.EdgeInsets.only(right: 10),
                  child: pw.Column(
                    children: List.generate((bienes.length / 2).ceil(), (index) {
                      final bien = bienes[index];
                      return pw.Container(
                        width: 215,
                        margin: const pw.EdgeInsets.only(bottom: 10),
                        padding: const pw.EdgeInsets.all(10),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: PdfColors.grey400),
                          borderRadius: const pw.BorderRadius.all(
                              pw.Radius.circular(5)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(bien['tipoBienNombre'] ?? '',
                                style: pw.TextStyle(
                                    font: boldFont, fontSize: 10)),
                            pw.SizedBox(height: 4),
                            pw.Text('Serial: ${bien['serial'] ?? ''}',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                            pw.Text(
                                'Localidad: ${bien['localidadName'] ?? ''}',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                            pw.Text('Estado: ${bien['estado'] ?? ''}',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
                // Segunda columna
                pw.Container(
                  margin: const pw.EdgeInsets.only(left: 10),
                  child: pw.Column(
                    children: List.generate(
                        bienes.length - (bienes.length / 2).ceil(), (index) {
                      final bien = bienes[index + (bienes.length / 2).ceil()];
                      return pw.Container(
                        width: 215,
                        margin: const pw.EdgeInsets.only(bottom: 10),
                        padding: const pw.EdgeInsets.all(10),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: PdfColors.grey400),
                          borderRadius: const pw.BorderRadius.all(
                              pw.Radius.circular(5)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(bien['tipoBienNombre'] ?? '',
                                style: pw.TextStyle(
                                    font: boldFont, fontSize: 10)),
                            pw.SizedBox(height: 4),
                            pw.Text('Serial: ${bien['serial'] ?? ''}',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                            pw.Text(
                                'Localidad: ${bien['localidadName'] ?? ''}',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                            pw.Text('Estado: ${bien['estado'] ?? ''}',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
            );

            return [
              header,
              pw.SizedBox(height: 10),
              title,
              pw.SizedBox(height: 10),
              companyInfo,
              pw.Divider(),
              bienesWidgets,
            ];
          },
          footer: (context) {
            // Mostrar total solo en la última página
            if (context.pageNumber == context.pagesCount) {
              return pw.Row(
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
                          'Total de Bienes: ${bienes.length}',
                          style: pw.TextStyle(font: boldFont, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
            return pw.SizedBox.shrink();
          },
        ),
      );

      final bytes = await pdf.save();
      final tempDir = await getTemporaryDirectory();
      final file = File(
          '${tempDir.path}/lista_bienes_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(bytes);

      if (!context.mounted) return;

      try {
        await Share.shareXFiles([XFile(file.path)], subject: titulo);
      } finally {
        await file.delete();
      }
    } catch (e, stack) {
      debugPrint('Error al generar PDF: $e\n$stack');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al generar el PDF: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
