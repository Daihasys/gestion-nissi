import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/service_model.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class PresupuestoPdfGenerator {
  static Future<void> generateAndSharePDF({
    required BuildContext context,
    required DocumentSnapshot presupuesto,
    required List<Service> services,
    required String nombreCliente,
    required String cedulaCliente,
    required String simboloMoneda,
  }) async {
    try {
      final pdf = pw.Document();
      final font = pw.Font.courier();
      final boldFont = pw.Font.courierBold();
      final facturaData = presupuesto.data() as Map<String, dynamic>;

      // Cargar el logo
      final ByteData logoBytes = await rootBundle.load('assets/logo_negro.png');
      final Uint8List logoUint8List = logoBytes.buffer.asUint8List();
      final logoImage = pw.MemoryImage(logoUint8List);

      // Generar QR con los datos actualizados
      final qrData = 'Tipo: Presupuesto\n'
          'ID: ${presupuesto.id}\n'
          'Cliente: $nombreCliente\n'
          'Documento: $cedulaCliente';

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
              // Encabezado con Logo, Título y QR
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  // Logo a la izquierda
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

                      // ID en gris y pequeño
                      pw.Text(
                        'ID: ${presupuesto.id}',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 8,
                          color: PdfColors.grey600,
                        ),
                      ),

                      // Fecha
                      pw.Text(
                        'Fecha: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
                        style: pw.TextStyle(font: font, fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),

              // Título centrado
              pw.Expanded(
                child: pw.Center(
                  child: pw.Text(
                    'PRESUPUESTO',
                    style: pw.TextStyle(font: boldFont, fontSize: 20),
                  ),
                ),
              ),

              pw.SizedBox(height: 10),

              // Información de la empresa
              pw.Text('Servicios Tecnicos e Inversiones Nissi C.A.',
                  style: pw.TextStyle(font: font, fontSize: 10)),
              pw.Text('RIF: J-412727279',
                  style: pw.TextStyle(font: font, fontSize: 10)),
              pw.Text('Dirección: Calle Deleite C/C 21 de Enero #85,',
                  style: pw.TextStyle(font: font, fontSize: 10)),
              pw.Text('Sector Centro, Valle de la Pascua, Edo Guárico.',
                  style: pw.TextStyle(font: font, fontSize: 10)),
              pw.Text('Teléfonos: 0414-2961833 - 0412-5005705',
                  style: pw.TextStyle(font: font, fontSize: 10)),

              pw.Divider(),

              // Información del cliente
              pw.Text('CLIENTE',
                  style: pw.TextStyle(font: boldFont, fontSize: 12)),
              pw.Text(nombreCliente,
                  style: pw.TextStyle(font: font, fontSize: 10)),
              pw.Text('Documento: $cedulaCliente',
                  style: pw.TextStyle(font: font, fontSize: 10)),

              pw.Divider(),

              // Lista de Servicios en 2 columnas
              pw.Text('Servicios',
                  style: pw.TextStyle(font: boldFont, fontSize: 12)),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Primera columna (izquierda)
                  pw.Column(
                    children:
                        List.generate((services.length + 1) ~/ 2, (index) {
                      final service = services[index];
                      return pw.Container(
                        width: 220,
                        padding: const pw.EdgeInsets.all(5),
                        margin: const pw.EdgeInsets.only(bottom: 5, right: 5),
                        decoration: pw.BoxDecoration(border: pw.Border.all()),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('${service.name} (${service.serial})',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                            pw.Text('Servicio: ${service.serviceName}',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                            pw.Text('Descripción: ${service.description}',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                            pw.Text('Precio: $simboloMoneda${service.price}',
                                style:
                                    pw.TextStyle(font: boldFont, fontSize: 10)),
                          ],
                        ),
                      );
                    }),
                  ),
                  pw.SizedBox(width: 10),
                  // Segunda columna (derecha)
                  pw.Column(
                    children: List.generate(services.length ~/ 2, (index) {
                      final service =
                          services[index + ((services.length + 1) ~/ 2)];
                      return pw.Container(
                        width: 220,
                        padding: const pw.EdgeInsets.all(5),
                        margin: const pw.EdgeInsets.only(bottom: 5),
                        decoration: pw.BoxDecoration(border: pw.Border.all()),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('${service.name} (${service.serial})',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                            pw.Text('Servicio: ${service.serviceName}',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                            pw.Text('Descripción: ${service.description}',
                                style: pw.TextStyle(font: font, fontSize: 10)),
                            pw.Text('Precio: $simboloMoneda${service.price}',
                                style:
                                    pw.TextStyle(font: boldFont, fontSize: 10)),
                          ],
                        ),
                      );
                    }),
                  ),
                ],
              ),

              pw.SizedBox(height: 10),

              // Lista de Extras en 2 columnas
              pw.Text('Extras',
                  style: pw.TextStyle(font: boldFont, fontSize: 12)),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Primera columna (izquierda)
                  pw.Column(
                    children: List.generate(
                      ((facturaData['extras'] as List<dynamic>).length + 1) ~/
                          2,
                      (index) {
                        final extra =
                            (facturaData['extras'] as List<dynamic>)[index];
                        return pw.Container(
                          width: 220,
                          padding: const pw.EdgeInsets.all(5),
                          margin: const pw.EdgeInsets.only(bottom: 5, right: 5),
                          decoration: pw.BoxDecoration(border: pw.Border.all()),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text('Descripción: ${extra['name']}',
                                  style:
                                      pw.TextStyle(font: font, fontSize: 10)),
                              pw.Text('Precio: $simboloMoneda${extra['price']}',
                                  style: pw.TextStyle(
                                      font: boldFont, fontSize: 10)),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  // Segunda columna (derecha)
                  pw.Column(
                    children: List.generate(
                      (facturaData['extras'] as List<dynamic>).length ~/ 2,
                      (index) {
                        final extra = (facturaData['extras'] as List<dynamic>)[
                            index +
                                ((facturaData['extras'] as List<dynamic>)
                                            .length +
                                        1) ~/
                                    2];
                        return pw.Container(
                          width: 220,
                          padding: const pw.EdgeInsets.all(5),
                          margin: const pw.EdgeInsets.only(bottom: 5),
                          decoration: pw.BoxDecoration(border: pw.Border.all()),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text('Descripción: ${extra['name']}',
                                  style:
                                      pw.TextStyle(font: font, fontSize: 10)),
                              pw.Text('Precio: $simboloMoneda${extra['price']}',
                                  style: pw.TextStyle(
                                      font: boldFont, fontSize: 10)),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),

              pw.Spacer(),

              // Totales, firma y nota
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  // Firma a la izquierda
                  pw.Container(
                    width: 200,
                    child: pw.Column(
                      children: [
                        pw.Divider(thickness: 0.5),
                        pw.SizedBox(height: 5),
                        pw.Text('Firma del Cliente',
                            style: pw.TextStyle(font: font, fontSize: 10)),
                        pw.Text(nombreCliente,
                            style: pw.TextStyle(font: font, fontSize: 10)),
                      ],
                    ),
                  ),

                  // Totales a la derecha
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
                            'Subtotal: $simboloMoneda${facturaData['subtotal']}',
                            style: pw.TextStyle(font: font, fontSize: 10)),
                        pw.Text(
                            'IVA (16%): $simboloMoneda${facturaData['iva']}',
                            style: pw.TextStyle(font: font, fontSize: 10)),
                        pw.Text(
                            'IGTF (3%): $simboloMoneda${facturaData['igtf']}',
                            style: pw.TextStyle(font: font, fontSize: 10)),
                        pw.Divider(color: PdfColors.grey400),
                        pw.Text('TOTAL: $simboloMoneda${facturaData['total']}',
                            style: pw.TextStyle(font: boldFont, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 10),

              // Nota centrada
              pw.Center(
                child: pw.Text(
                  'Nota: Presupuesto válido por 5 días, el precio es aproximado por lo que está sujeto a cambios',
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 8,
                    color: PdfColors.grey600,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      );

      final bytes = await pdf.save();
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/presupuesto_${presupuesto.id}.pdf');
      await file.writeAsBytes(bytes);

      if (!context.mounted) return;
      await Share.shareXFiles([XFile(file.path)], subject: 'Presupuesto');
      await file.delete();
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
