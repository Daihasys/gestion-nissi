import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../paginas/clientes/cliente.dart';

class ClientesPdfGenerator {
  static Future<void> generateAndSharePDF({
    required BuildContext context,
    required List<Cliente> clientes,
    required String titulo,
    required String tipo,
  }) async {
    try {
      if (!context.mounted) return;
      
      // Debug: Verificar los clientes recibidos
      print('DEBUG PDF Generator - Clientes recibidos: ${clientes.length}');
      if (clientes.isNotEmpty) {
        print('DEBUG PDF Generator - Primer cliente: ${clientes.first.name}');
      } else {
        print('DEBUG PDF Generator - ERROR: Lista de clientes vacía');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: No se recibieron clientes para generar el PDF'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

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
          'Total Clientes: ${clientes.length}';

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.letter,
          margin: pw.EdgeInsets.all(2.5 * PdfPageFormat.cm),
          build: (context) {
            return [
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

              // Lista de clientes
              ...clientes.map((cliente) {
                print('DEBUG PDF Generator - Procesando cliente: ${cliente.name}');
                return pw.Container(
                  width: double.infinity,
                  margin: const pw.EdgeInsets.only(bottom: 6),
                  padding: const pw.EdgeInsets.all(6),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400, width: 1),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                    color: PdfColors.grey50,
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // Nombre en negrita
                      pw.Text(
                        cliente.name,
                        style: pw.TextStyle(font: boldFont, fontSize: 10),
                      ),
                      pw.SizedBox(height: 2),
                      // Información en líneas compactas
                      pw.Text(
                        'ID: ${cliente.id} | Tel: ${cliente.phone} | Email: ${cliente.email}',
                        style: pw.TextStyle(font: font, fontSize: 8),
                      ),
                      pw.Text(
                        'Dir: ${cliente.address} | Localidad: ${cliente.locality}',
                        style: pw.TextStyle(font: font, fontSize: 8),
                      ),
                    ],
                  ),
                );
              }),
            ];
          },
          footer: (context) {
            // Mostrar total solo en la última página
            if (context.pageNumber == context.pagesCount) {
              return pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey200,
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                ),
                child: pw.Text(
                  'Total de Clientes: ${clientes.length}',
                  style: pw.TextStyle(font: boldFont, fontSize: 12),
                  textAlign: pw.TextAlign.center,
                ),
              );
            }
            return pw.SizedBox.shrink();
          },
        ),
      );

      final bytes = await pdf.save();
      final tempDir = await getTemporaryDirectory();
      final file = File(
          '${tempDir.path}/lista_clientes_${DateTime.now().millisecondsSinceEpoch}.pdf');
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
