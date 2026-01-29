import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';

class HistorialPdfGenerator {
  static Future<void> generateAndSharePDF({
    required BuildContext context,
    required List<DocumentSnapshot> documentos,
    required List<DocumentSnapshot> clientes,
    required String tipoDocumento,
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
      final qrData = 'Tipo: Historial de ${tipoDocumento}s\n'
          'Fecha: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}\n'
          'Total Documentos: ${documentos.length}';

      // Función para crear el encabezado de página
      pw.Widget buildPageHeader(pw.Context context) {
        return pw.Column(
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
                'HISTORIAL DE ${tipoDocumento.toUpperCase()}S',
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
          ],
        );
      }

      // Función para crear la tabla de documentos
      pw.Widget buildDocumentTable(List<DocumentSnapshot> pageDocumentos) {
        return pw.Container(
          margin: const pw.EdgeInsets.symmetric(vertical: 10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey400),
            borderRadius:
                const pw.BorderRadius.all(pw.Radius.circular(5)),
          ),
          child: pw.TableHelper.fromTextArray(
            context: null,
            headerDecoration: pw.BoxDecoration(
              color: PdfColors.grey200,
              borderRadius: const pw.BorderRadius.vertical(
                top: pw.Radius.circular(5),
              ),
            ),
            headerStyle: pw.TextStyle(
              font: boldFont,
              fontSize: 10,
            ),
            cellStyle: pw.TextStyle(
              font: font,
              fontSize: 8, // Even smaller font to maximize space
            ),
            cellAlignment: pw.Alignment.center,
            headerAlignment: pw.Alignment.center,
            headers: ['Fecha', 'Cliente', 'Total'],
            data: pageDocumentos.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final fechaField = tipoDocumento == 'Recibo'
                  ? 'fechaEmision'
                  : 'fechaCreacion';
              final Timestamp? fechaTimestamp =
                  data[fechaField] as Timestamp?;
              final DateTime fecha =
                  fechaTimestamp?.toDate() ?? DateTime.now();
              final formattedDate =
                  DateFormat('dd/MM/yyyy HH:mm').format(fecha);
              
              // Modificar para manejar documentos sin cliente específico
              final String clienteId =
                  doc.reference.parent.parent?.id ?? '';
              String cliente = 'Sin cliente asignado';
              
              // Intentar encontrar el nombre del cliente si está disponible
              try {
                final clienteDoc = clientes.firstWhere(
                  (c) => c.id == clienteId,
                  orElse: () => throw StateError('Cliente no encontrado'),
                );
                cliente = clienteDoc['name'] as String;
              } catch (_) {
                // Si no se encuentra el cliente, mantener 'Sin cliente asignado'
              }
              
              final total = data['total']?.toStringAsFixed(2) ?? '0.00';
              final moneda = data['moneda'] ?? 'Dólares';
              final simboloMoneda = moneda == 'Dólares' ? '\$' : 'Bs';

              return [
                formattedDate,
                cliente,
                '$simboloMoneda$total',
              ];
            }).toList(),
          ),
        );
      }

      // Función para crear el pie de página con totales
      pw.Widget buildTotalsFooter() {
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
                    'TOTAL',
                    style: pw.TextStyle(font: boldFont, fontSize: 12),
                  ),
                  pw.SizedBox(height: 5),
                  if (documentos.any((doc) {
                    final moneda =
                        (doc.data() as Map<String, dynamic>)['moneda'];
                    return moneda == 'Dólares' || moneda == 'Divisas';
                  }))
                    pw.Text(
                      'Divisas: \$${documentos.where((doc) {
                            final moneda = (doc.data()
                                as Map<String, dynamic>)['moneda'];
                            return moneda == 'Dólares' ||
                                moneda == 'Divisas';
                          }).fold(0.0, (sum, doc) => sum + ((doc.data() as Map<String, dynamic>)['total'] ?? 0.0)).toStringAsFixed(2)}',
                      style: pw.TextStyle(font: font, fontSize: 10),
                    ),
                  if (documentos.any((doc) =>
                      (doc.data() as Map<String, dynamic>)['moneda'] ==
                      'Bolívares'))
                    pw.Text(
                      'Bolívares: Bs${documentos.where((doc) => (doc.data() as Map<String, dynamic>)['moneda'] == 'Bolívares').fold(0.0, (sum, doc) => sum + ((doc.data() as Map<String, dynamic>)['total'] ?? 0.0)).toStringAsFixed(2)}',
                      style: pw.TextStyle(font: font, fontSize: 10),
                    ),
                ],
              ),
            ),
          ],
        );
      }

      // Dividir documentos en páginas de manera dinámica
      final pageFormat = PdfPageFormat.letter;
      final margins = pw.EdgeInsets.fromLTRB(
          3.0 * PdfPageFormat.cm,
          3.0 * PdfPageFormat.cm,
          4.0 * PdfPageFormat.cm,
          3.0 * PdfPageFormat.cm);

      // Calcular espacio disponible dinámicamente
      pw.Page createPage(List<DocumentSnapshot> pageDocumentos, bool isLastPage) {
        return pw.Page(
          pageFormat: pageFormat,
          margin: margins,
          build: (context) {
            final headerWidget = buildPageHeader(context);
            final tableWidget = buildDocumentTable(pageDocumentos);
            final footerWidget = isLastPage ? buildTotalsFooter() : pw.SizedBox.shrink();

            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                headerWidget,
                tableWidget,
                pw.Expanded(child: pw.Container()), // Flexible spacer
                footerWidget,
              ],
            );
          },
        );
      }

      // Generar páginas
      for (int i = 0; i < documentos.length; i += 20) { // Aumentar a 20 para maximizar espacio
        final pageDocumentos = documentos.skip(i).take(20).toList();
        final isLastPage = i + 20 >= documentos.length;
        
        pdf.addPage(createPage(pageDocumentos, isLastPage));
      }

      final bytes = await pdf.save();
      final tempDir = await getTemporaryDirectory();
      final file = File(
          '${tempDir.path}/historial_${tipoDocumento.toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(bytes);

      if (!context.mounted) return;

      try {
        await Share.shareXFiles(
          [XFile(file.path)],
          subject: 'Historial de ${tipoDocumento}s',
        );
      } finally {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Error al generar PDF: $e');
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
