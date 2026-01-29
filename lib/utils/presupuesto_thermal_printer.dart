import 'package:flutter/material.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/service_model.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ThermalPrinterManager {
  static BlueThermalPrinter printer = BlueThermalPrinter.instance;

  static Future<void> printPresupuesto({
    required BuildContext context,
    required DocumentSnapshot presupuesto,
    required List<Service> services,
    required String nombreCliente,
    required String cedulaCliente,
    required String simboloMoneda,
  }) async {
    try {
      await _connectPrinter(context);
      await _printContent(
        presupuesto: presupuesto,
        services: services,
        nombreCliente: nombreCliente,
        cedulaCliente: cedulaCliente,
        simboloMoneda: simboloMoneda,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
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
    required DocumentSnapshot presupuesto,
    required List<Service> services,
    required String nombreCliente,
    required String cedulaCliente,
    required String simboloMoneda,
  }) async {
    final facturaData = presupuesto.data() as Map<String, dynamic>;
    final bool aprobado = facturaData['aprovacion'] ?? false;
    final bool presupuestoValido = aprobado;

    final List<String> lines = [
      '\x1B\x21\x30', // Texto grande y centrado
      presupuestoValido ? 'PRESUPUESTO\n' : 'PRESUPUESTO RECHAZADO\n',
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
      'Fecha: ${_formatDate(presupuesto['fechaCreacion'])}\n',
      '--------------------------------\n',
      '--------------------------------\n',
      '\x1B\x21\x01', // Texto mediano
      'CLIENTE\n',
      '\x1B\x21\x00', // Texto normal
      '$nombreCliente\n',
      'Doc: $cedulaCliente\n',
      '================================\n',
      '================================\n',
      '\x1B\x21\x01', // Texto mediano
      'SERVICIOS\n',
      '\x1B\x21\x00', // Texto normal
      ...await _formatServices(services, simboloMoneda),
      ...await _formatExtras(presupuesto['extras'] ?? [], simboloMoneda),
      '================================\n',
      '================================\n',
      ...await _formatTotals(presupuesto, simboloMoneda),
      '\n',
      'NOTA: Presupuesto válido por 5 días\n',
      '\n',
      'ID: ${presupuesto.id}\n',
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
      presupuesto.id,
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
      List<Service> services, String simboloMoneda) async {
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
      DocumentSnapshot presupuesto, String simboloMoneda) async {
    return [
      '\nSubtotal: $simboloMoneda${presupuesto['subtotal']}\n',
      'IVA (16%): $simboloMoneda${presupuesto['iva']}\n',
      'IGTF (3%): $simboloMoneda${presupuesto['igtf']}\n',
      '================================\n',
      '================================\n',
      '\x1B\x21\x20', // Texto mediano y negrita
      'Total: $simboloMoneda${presupuesto['total']}\n',
      '\x1B\x21\x00', // Volver a texto normal
    ];
  }

  static Future<void> showPreview({
    required BuildContext context,
    required DocumentSnapshot presupuesto,
    required List<Service> services,
    required String nombreCliente,
    required String cedulaCliente,
    required String simboloMoneda,
  }) async {
    await _generatePreviewContent(
      context: context,
      presupuesto: presupuesto,
      services: services,
      nombreCliente: nombreCliente,
      cedulaCliente: cedulaCliente,
      simboloMoneda: simboloMoneda,
    );
  }

  static Future<void> _generatePreviewContent({
    required BuildContext context,
    required DocumentSnapshot presupuesto,
    required List<Service> services,
    required String nombreCliente,
    required String cedulaCliente,
    required String simboloMoneda,
  }) async {
    final facturaData = presupuesto.data() as Map<String, dynamic>;

    // Verificar estados
    final bool tieneAprovacion = facturaData.containsKey('aprovacion');
    final bool aprobado = facturaData['aprovacion'] ?? false;

    // Determinar estado y estilo
    String estadoPresupuesto;
    Color colorEstado;

    if (!tieneAprovacion) {
      estadoPresupuesto = 'PRESUPUESTO PENDIENTE';
      colorEstado = Colors.blue;
    } else if (!aprobado) {
      estadoPresupuesto = 'PRESUPUESTO RECHAZADO';
      colorEstado = Colors.red;
    } else {
      estadoPresupuesto = 'PRESUPUESTO APROBADO';
      colorEstado = Colors.green;
    }

    // Generar las listas de widgets
    final servicesWidgets =
        await _generateServicesPreview(services, simboloMoneda);
    final extrasWidgets = await _generateExtrasPreview(
        presupuesto['extras'] ?? [], simboloMoneda);
    final totalsWidgets =
        await _generateTotalsPreview(presupuesto, simboloMoneda);

    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Stack(
          children: [
            SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: Text(
                            estadoPresupuesto,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: colorEstado,
                            ),
                            softWrap: true,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    Divider(),
                    // Información de la empresa
                    Text(
                      'Servicios Tecnicos e Inversiones Nissi C.A.',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('RIF: J-41227279-9'),
                    Text(
                        'Dir: Calle Deleite C/C 21 de Enero\n#85, Sector Centro,\nValle de la Pascua, Edo Guárico.'),
                    Text('Telf: 04142961833 - 04125005705'),
                    Divider(),
                    // Fecha
                    Text('Fecha: ${_formatDate(presupuesto['fechaCreacion'])}'),
                    Divider(),
                    // Información del cliente
                    Text('CLIENTE',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(nombreCliente),
                    Text('Doc: $cedulaCliente'),
                    Divider(),
                    // Servicios
                    Text('SERVICIOS',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    ...servicesWidgets,
                    if (extrasWidgets.isNotEmpty) ...[
                      Divider(),
                      ...extrasWidgets,
                    ],
                    Divider(),
                    // Totales
                    ...totalsWidgets,
                    SizedBox(height: 20),
                    Center(
                      child: QrImageView(
                        data: presupuesto.id,
                        size: 100,
                      ),
                    ),
                    Center(
                      child: Text(
                        'ID: ${presupuesto.id}',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    SizedBox(height: 60),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await printPresupuesto(
                    context: context,
                    presupuesto: presupuesto,
                    services: services,
                    nombreCliente: nombreCliente,
                    cedulaCliente: cedulaCliente,
                    simboloMoneda: simboloMoneda,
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
      List<Service> services, String simboloMoneda) async {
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
      DocumentSnapshot presupuesto, String simboloMoneda) async {
    return [
      Align(
        alignment: Alignment.centerRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('Subtotal: $simboloMoneda${presupuesto['subtotal']}'),
            Text('IVA (16%): $simboloMoneda${presupuesto['iva']}'),
            Text('IGTF (3%): $simboloMoneda${presupuesto['igtf']}'),
            Text(
              'TOTAL: $simboloMoneda${presupuesto['total']}',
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
}
