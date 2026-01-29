import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

class TiposServicioPdfGenerator {
  static Future<void> generateAndSharePDF({
    required BuildContext context,
    required List<dynamic> tiposServicio,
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
          'Total Servicios: ${tiposServicio.length}';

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
              pw.Row(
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
              ),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Text(
                  titulo.toUpperCase(),
                  style: pw.TextStyle(font: boldFont, fontSize: 20),
                ),
              ),
              pw.SizedBox(height: 10),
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
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    margin: const pw.EdgeInsets.only(right: 10),
                    child: pw.Column(
                      children: List.generate((tiposServicio.length / 2).ceil(),
                          (index) {
                        final tipoServicio = tiposServicio[index];
                        return pw.Container(
                          width: 215,
                          margin: const pw.EdgeInsets.only(bottom: 10),
                          padding: const pw.EdgeInsets.all(10),
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: PdfColors.grey400),
                            borderRadius: const pw.BorderRadius.all(
                                pw.Radius.circular(5)),
                          ),
                          child: pw.Text(
                            tipoServicio['nombre'] ?? '',
                            style: pw.TextStyle(font: font, fontSize: 10),
                          ),
                        );
                      }),
                    ),
                  ),
                  pw.Container(
                    margin: const pw.EdgeInsets.only(left: 10),
                    child: pw.Column(
                      children: List.generate(
                          tiposServicio.length -
                              (tiposServicio.length / 2).ceil(), (index) {
                        final tipoServicio = tiposServicio[
                            index + (tiposServicio.length / 2).ceil()];
                        return pw.Container(
                          width: 215,
                          margin: const pw.EdgeInsets.only(bottom: 10),
                          padding: const pw.EdgeInsets.all(10),
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: PdfColors.grey400),
                            borderRadius: const pw.BorderRadius.all(
                                pw.Radius.circular(5)),
                          ),
                          child: pw.Text(
                            tipoServicio['nombre'] ?? '',
                            style: pw.TextStyle(font: font, fontSize: 10),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
              pw.Spacer(),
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
                          'Total de Tipos de Servicio: ${tiposServicio.length}',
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

      final bytes = await pdf.save();
      final tempDir = await getTemporaryDirectory();
      final file = File(
          '${tempDir.path}/tipos_servicio_${DateTime.now().millisecondsSinceEpoch}.pdf');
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
          backgroundColor: Colors.red,
          content: Text('Error al generar el PDF: ${e.toString()}'),
        ),
      );
    }
  }
}
