import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';

class Historial2PdfGenerator {
  static Future<void> generateAndSharePDF({
    required BuildContext context,
    required List<dynamic> facturas,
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

      // Cargar el logo
      final ByteData logoBytes = await rootBundle.load('assets/logo_negro.png');
      final Uint8List logoUint8List = logoBytes.buffer.asUint8List();
      final logoImage = pw.MemoryImage(logoUint8List);

      // Generar QR con los datos
      final qrData = 'Tipo: $titulo\n'
          'Fecha: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}\n'
          'Total Registros: ${facturas.length}';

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

              // Título centrado debajo del logo y QR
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

              // Lista de facturas en dos columnas exactas
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Primera columna
                  pw.Container(
                    margin: const pw.EdgeInsets.only(right: 10),
                    child: pw.Column(
                      children:
                          List.generate((facturas.length / 2).ceil(), (index) {
                        final factura = facturas[index];
                        final fechaEmision =
                            (factura['fechaEmision'] as Timestamp).toDate();
                        final formattedDate = DateFormat('dd/MM/yyyy hh:mm a')
                            .format(fechaEmision);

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
                              pw.Text('Fecha: $formattedDate',
                                  style: pw.TextStyle(
                                      font: boldFont, fontSize: 10)),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                  'Cliente: ${factura['nombreCliente'] ?? 'No disponible'}',
                                  style:
                                      pw.TextStyle(font: font, fontSize: 10)),
                              pw.Text(
                                  'Documento: ${factura['clienteId'] ?? 'No disponible'}',
                                  style:
                                      pw.TextStyle(font: font, fontSize: 10)),
                              pw.Text(
                                  'Servicios: ${(factura['servicios'] as List?)?.length ?? 0}',
                                  style:
                                      pw.TextStyle(font: font, fontSize: 10)),
                              pw.Text(
                                  'Total: ${factura['moneda'] == 'Dólares' ? '\$' : 'Bs'} ${factura['total']?.toString() ?? '0.0'}',
                                  style: pw.TextStyle(
                                      font: boldFont, fontSize: 10)),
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
                          facturas.length - (facturas.length / 2).ceil(),
                          (index) {
                        final factura =
                            facturas[index + (facturas.length / 2).ceil()];
                        final fechaEmision =
                            (factura['fechaEmision'] as Timestamp).toDate();
                        final formattedDate = DateFormat('dd/MM/yyyy hh:mm a')
                            .format(fechaEmision);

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
                              pw.Text('Fecha: $formattedDate',
                                  style: pw.TextStyle(
                                      font: boldFont, fontSize: 10)),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                  'Cliente: ${factura['nombreCliente'] ?? 'No disponible'}',
                                  style:
                                      pw.TextStyle(font: font, fontSize: 10)),
                              pw.Text(
                                  'Documento: ${factura['clienteId'] ?? 'No disponible'}',
                                  style:
                                      pw.TextStyle(font: font, fontSize: 10)),
                              pw.Text(
                                  'Servicios: ${(factura['servicios'] as List?)?.length ?? 0}',
                                  style:
                                      pw.TextStyle(font: font, fontSize: 10)),
                              pw.Text(
                                  'Total: ${factura['moneda'] == 'Dólares' ? '\$' : 'Bs'} ${factura['total']?.toString() ?? '0.0'}',
                                  style: pw.TextStyle(
                                      font: boldFont, fontSize: 10)),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),

              pw.Spacer(),

              // Totales con el mismo estilo del presupuesto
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
                          'Total de Registros: ${facturas.length}',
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
          '${tempDir.path}/historial_${DateTime.now().millisecondsSinceEpoch}.pdf');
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
