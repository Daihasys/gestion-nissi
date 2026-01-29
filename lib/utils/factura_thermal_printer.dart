import 'package:flutter/material.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/factura_service_model.dart';
import 'package:qr_flutter/qr_flutter.dart';

class FacturaThermalPrinter {
  static BlueThermalPrinter printer = BlueThermalPrinter.instance;

  static Future<void> showPrintPreview({
    required BuildContext context,
    required DocumentSnapshot factura,
    required List<FacturaService> services,
    required String nombreCliente,
    required String simboloMoneda,
    required String clienteId,
  }) async {
    final facturaData = factura.data() as Map<String, dynamic>;

    // Generar widgets para servicios
    final servicesWidgets =
        await _generateServicesPreview(services, simboloMoneda);

    // Generar widgets para extras
    final extrasWidgets = await _generateExtrasPreview(
        facturaData['extras'] ?? [], simboloMoneda);

    // Generar widgets para totales
    final totalsWidgets = await _generateTotalsPreview(factura, simboloMoneda);

    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Recibo',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Stack(
          children: [
            SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DATOS DE LA EMPRESA',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('Servicios Tecnicos e Inversiones Nissi C.A.'),
                  Text('RIF: J-41227279-9'),
                  Text('Dir: Calle Deleite C/C 21 de Enero #85'),
                  Text('Sector Centro, Valle de la Pascua, Edo Guárico'),
                  Text('Telf: 04142961833 - 04125005705'),
                  Divider(),
                  Text('CLIENTE',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(nombreCliente),
                  Text('Doc: $clienteId'),
                  Divider(),
                  Text('SERVICIOS',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  ...servicesWidgets,
                  if (extrasWidgets.isNotEmpty) ...[
                    Divider(),
                    ...extrasWidgets,
                  ],
                  Divider(),
                  ...totalsWidgets,
                  SizedBox(height: 20),
                  Center(
                    child: QrImageView(
                      data: factura.id,
                      size: 100,
                    ),
                  ),
                  Center(
                    child: Text(
                      'ID: ${factura.id}',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  SizedBox(height: 60),
                ],
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: FloatingActionButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await showPrintDialog(
                    context: context,
                    factura: factura,
                    services: services,
                    nombreCliente: nombreCliente,
                    simboloMoneda: simboloMoneda,
                    clienteId: clienteId,
                  );
                },
                backgroundColor: Colors.blue,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.print, color: Colors.white),
                    Text(
                      'Imprimir',
                      style: TextStyle(fontSize: 10, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<List<Widget>> _generateServicesPreview(
      List<FacturaService> services, String simboloMoneda) async {
    List<Widget> widgets = [];
    for (var service in services) {
      widgets.addAll([
        SizedBox(height: 10),
        Text(
          service.name,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        Text('Serial: ${service.serial}'),
        Text('Servicio: ${service.serviceName}'),
        Text('Descripción: ${service.description}'),
        Text(
          'Precio: $simboloMoneda${service.price}',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ]);
    }
    return widgets;
  }

  static Future<List<Widget>> _generateExtrasPreview(
      List<dynamic> extras, String simboloMoneda) async {
    List<Widget> widgets = [];
    if (extras.isNotEmpty) {
      widgets.add(
        Text('EXTRAS:', style: TextStyle(fontWeight: FontWeight.bold)),
      );
      for (var extra in extras) {
        widgets.addAll([
          SizedBox(height: 5),
          Text(extra['name']),
          Text(
            'Precio: $simboloMoneda${extra['price']}',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ]);
      }
    }
    return widgets;
  }

  static Future<List<Widget>> _generateTotalsPreview(
      DocumentSnapshot factura, String simboloMoneda) async {
    return [
      Align(
        alignment: Alignment.centerRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('Subtotal: $simboloMoneda${factura['subtotal']}'),
            Text('IVA (16%): $simboloMoneda${factura['iva']}'),
            Text('IGTF (3%): $simboloMoneda${factura['igtf']}'),
            Text(
              'TOTAL: $simboloMoneda${factura['total']}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  static Future<void> printFactura({
    required BuildContext context,
    required DocumentSnapshot factura,
    required List<FacturaService> services,
    required String nombreCliente,
    required String simboloMoneda,
    required String clienteId,
  }) async {
    try {
      List<String> lines = [
        '\x1B\x21\x30', // Texto grande y centrado
        'RECIBO\n',
        '\x1B\x21\x00', // Texto normal
        'Servicios Tecnicos e Inversiones\n',
        'Nissi C.A.\n',
        'RIF: J-41227279-9\n',
        'Dir: Calle Deleite C/C 21 de Enero #85\n',
        'Sector Centro, Valle de la Pascua\n',
        'Edo Guárico\n',
        'Telf: 04142961833 - 04125005705\n',
        // ... resto del contenido de impresión ...
      ];

      // Imprimir contenido
      for (String line in lines) {
        await printer.printCustom(
          line.trim(),
          0,
          1, // Centrado
        );
      }

      // ... resto del código de impresión ...
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al imprimir: $e')),
        );
      }
    }
  }

  static Future<void> _connectPrinter(BuildContext context) async {
    final List<BluetoothDevice> devices = await printer.getBondedDevices();

    if (devices.isEmpty) {
      throw Exception('No hay dispositivos Bluetooth disponibles');
    }

    final BluetoothDevice selectedPrinter =
        await _showPrinterSelection(context, devices);

    final bool? connected = await printer.connect(selectedPrinter);

    if (connected != true) {
      throw Exception('No se pudo conectar con la impresora');
    }
  }

  static Future<BluetoothDevice> _showPrinterSelection(
      BuildContext context, List<BluetoothDevice> devices) async {
    final BluetoothDevice? selected = await showDialog<BluetoothDevice>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Seleccionar Impresora'),
        content: SingleChildScrollView(
          child: Column(
            children: devices.map((device) {
              return ListTile(
                title: Text(device.name ?? ''),
                subtitle: Text(device.address ?? ''),
                onTap: () => Navigator.pop(context, device),
              );
            }).toList(),
          ),
        ),
      ),
    );

    if (selected == null) {
      throw Exception('No se seleccionó ninguna impresora');
    }

    return selected;
  }

  static Future<void> _printContent({
    required DocumentSnapshot factura,
    required List<FacturaService> services,
    required String nombreCliente,
    required String clienteId,
    required String simboloMoneda,
    required bool esFacturado,
  }) async {
    final List<String> lines = [
      '\x1B\x21\x30', // Texto grande y centrado
      esFacturado ? 'RECIBO\n' : 'SERVICIO CANCELADO\n',
      '\x1B\x21\x00', // Texto normal
      '================================\n',
      '================================\n',
      '\x1B\x21\x01', // Texto mediano
      'Servicios Tecnicos e\nInversiones Nissi C.A.\n',
      '\x1B\x21\x00', // Texto normal
      'RIF: J-41227279-9\n',
      'Dir: Calle Deleite C/C 21 de Enero\n#85, Sector Centro,\nValle de la Pascua, Edo Guárico.\n',
      'Telf: 04142961833 - 04125005705\n',
      '================================\n',
      '================================\n',
      'Fecha: ${_formatDate(factura['fechaCreacion'])}\n',
      '--------------------------------\n',
      '--------------------------------\n',
      '\x1B\x21\x01', // Texto mediano
      'CLIENTE\n',
      '\x1B\x21\x00', // Texto normal
      '$nombreCliente\n',
      'Doc: $clienteId\n',
      '================================\n',
      '================================\n',
      '\x1B\x21\x01', // Texto mediano
      'SERVICIOS\n',
      '\x1B\x21\x00', // Texto normal
      ...await _formatServices(services, simboloMoneda),
      ...await _formatExtras(factura['extras'] ?? [], simboloMoneda),
      '================================\n',
      '================================\n',
      ...await _formatTotals(factura, simboloMoneda),
      '\n',
      'ID: ${factura.id}\n',
      '\n\n',
    ];

    // Imprimir contenido
    for (String line in lines) {
      await printer.printCustom(
        line.trim(),
        0,
        1, // Centrado
      );
    }

    // Imprimir QR
    await printer.printQRcode(
      factura.id,
      200,
      200,
      1,
    );

    await printer.printNewLine();
    await printer.paperCut();
  }

  static String _formatDate(Timestamp timestamp) {
    final DateTime date = timestamp.toDate();
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}';
  }

  static Future<List<String>> _formatServices(
      List<FacturaService> services, String simboloMoneda) async {
    final List<String> lines = [];
    for (var service in services) {
      lines.addAll([
        '\n${service.name}\n',
        'Serial: ${service.serial}\n',
        'Servicio: ${service.serviceName}\n',
        'Desc: ${service.description}\n',
        '\x1B\x21\x01', // Texto mediano
        'Precio: $simboloMoneda${service.price}\n',
        '\x1B\x21\x00', // Texto normal
        '--------------------------------\n',
        '--------------------------------\n',
      ]);
    }
    return lines;
  }

  static Future<List<String>> _formatExtras(
      List<dynamic> extras, String simboloMoneda) async {
    final List<String> lines = [];
    if (extras.isNotEmpty) {
      lines.add('EXTRAS:\n');
      for (var extra in extras) {
        lines.addAll([
          '${extra['name']}\n',
          'Precio: $simboloMoneda${extra['price']}\n',
          '--------------------------------\n',
          '--------------------------------\n',
        ]);
      }
    }
    return lines;
  }

  static Future<List<String>> _formatTotals(
      DocumentSnapshot factura, String simboloMoneda) async {
    return [
      '\nSubtotal: $simboloMoneda${factura['subtotal']}\n',
      'IVA (16%): $simboloMoneda${factura['iva']}\n',
      'IGTF (3%): $simboloMoneda${factura['igtf']}\n',
      '================================\n',
      '================================\n',
      '\x1B\x21\x20', // Texto mediano y negrita
      'Total: $simboloMoneda${factura['total']}\n',
      '\x1B\x21\x00', // Volver a texto normal
    ];
  }

  static Future<void> showPrintDialog({
    required BuildContext context,
    required DocumentSnapshot factura,
    required List<FacturaService> services,
    required String nombreCliente,
    required String simboloMoneda,
    required String clienteId,
  }) async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Imprimir Recibo'),
          content: const Text('¿Desea imprimir el recibo?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await printFactura(
                  context: context,
                  factura: factura,
                  services: services,
                  nombreCliente: nombreCliente,
                  simboloMoneda: simboloMoneda,
                  clienteId: clienteId,
                );
              },
              child: const Text('Imprimir'),
            ),
          ],
        );
      },
    );
  }
}
