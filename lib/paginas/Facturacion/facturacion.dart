import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../utils/factura_service_model.dart';
import '../../../utils/service_model.dart';
import '../../../utils/presupuesto_thermal_printer.dart';
import '../../../utils/factura_thermal_printer.dart';
import '../../../utils/factura_pdf_generator.dart';

class FacturacionPage extends StatefulWidget {
  const FacturacionPage({super.key});

  @override
  FacturacionPageState createState() => FacturacionPageState();
}

class FacturacionPageState extends State<FacturacionPage> {
  List<DocumentSnapshot> presupuestos = [];
  static bool hasPendingApprovals = false;
  bool isLoadingPresupuestos = false;
  int _userLevel = 1;

  @override
  void initState() {
    super.initState();
    _getUserLevel();
    _loadPresupuestos();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadPresupuestos(); // Verifica los presupuestos al volver a esta página
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(kToolbarHeight + 20),
        child: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
            onPressed: () => Navigator.of(context).pop(),
          ),
          flexibleSpace: SafeArea(
            child: Row(
              children: [
                const SizedBox(width: 56),
                Image.asset(
                  'assets/logo_blanco.png',
                  fit: BoxFit.contain,
                  width: 50,
                  height: 50,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Servicios Terminados',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 24.0,
                    ),
                    overflow: TextOverflow.visible,
                  ),
                ),
              ],
            ),
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
          automaticallyImplyLeading: false,
        ),
      ),
      body: Column(
        children: [
          // Barra de búsqueda (opcional)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                labelText: 'Buscar',
                labelStyle: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                ),
                prefixIcon: Icon(Icons.search,
                    color: Theme.of(context).colorScheme.primary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                    width: 1.5,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.secondary,
                    width: 2.0,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
          Expanded(
            child: isLoadingPresupuestos
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 50,
                              height: 50,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Theme.of(context).primaryColor,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.receipt_long,
                              size: 30,
                              color: Theme.of(context).primaryColor,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Cargando presupuestos...',
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : presupuestos.isEmpty
                    ? const Center(
                        child: Text('No quedan servicios por facturar'))
                    : ListView.builder(
                        itemCount: presupuestos.length,
                        itemBuilder: (context, index) {
                          final documento = presupuestos[index];
                          final data = documento.data() as Map<String, dynamic>;
                          final esRecibo =
                              documento.reference.path.contains('factura');

                          // Obtener la fecha según el tipo
                          final fechaField =
                              esRecibo ? 'fechaEmision' : 'fechaCreacion';
                          final fechaCreacion = data[fechaField] as Timestamp;
                          final formattedDate = DateFormat('dd/MM/yyyy hh:mm a')
                              .format(fechaCreacion.toDate());

                          var clienteRef = documento.reference.parent.parent;
                          return FutureBuilder<DocumentSnapshot>(
                            future: clienteRef?.get(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const ListTile(
                                  title: Text('Cargando...'),
                                  enabled: false,
                                );
                              }

                              if (!snapshot.hasData || snapshot.data == null) {
                                return const Text('Cliente no encontrado');
                              }

                              var clienteData = snapshot.data!;
                              var clienteInfo =
                                  clienteData.data() as Map<String, dynamic>;
                              var nombreCliente =
                                  clienteInfo['name'] ?? 'Desconocido';
                              var cedulaCliente =
                                  clienteInfo['id'] ?? 'Desconocido';

                              // Construir la lista de servicios
                              var servicios = (data['servicios'] as List)
                                  .map((serviceData) {
                                var servData =
                                    serviceData as Map<String, dynamic>;
                                return FacturaService(
                                  id: servData['id'] ?? '',
                                  uniqueId: servData['uniqueId'] ?? '',
                                  name: servData['name'] ?? '',
                                  serial: servData['serial'] ?? '',
                                  serviceName: servData['serviceName'] ?? '',
                                  price: servData['price']?.toDouble() ?? 0.0,
                                  currency: servData['currency'] ?? '',
                                  description: servData['description'] ?? '',
                                  bienId: servData['bienId'] ?? '',
                                );
                              }).toList();

                              return Card(
                                elevation: 4,
                                margin: const EdgeInsets.symmetric(
                                    vertical: 6, horizontal: 16),
                                child: IntrinsicHeight(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Fecha: $formattedDate',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                'Cliente: $nombreCliente',
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Documento: $cedulaCliente',
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Tipo: ${esRecibo ? "Recibo" : "Presupuesto"}',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .secondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (esRecibo)
                                        Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceEvenly,
                                            children: [
                                              // Solo mostrar los botones si el usuario es nivel 3
                                              if (_userLevel == 3) ...[
                                                // Botón Ver Recibo
                                                FloatingActionButton(
                                                  heroTag: 'ver$index',
                                                  onPressed: () {
                                                    FacturaThermalPrinter
                                                        .showPrintPreview(
                                                      context: context,
                                                      factura: documento,
                                                      services: servicios,
                                                      nombreCliente:
                                                          nombreCliente,
                                                      simboloMoneda:
                                                          data['moneda'] ==
                                                                  'Dólares'
                                                              ? '\$'
                                                              : 'Bs.',
                                                      clienteId: cedulaCliente,
                                                    );
                                                  },
                                                  mini: true,
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: const [
                                                      Icon(Icons.remove_red_eye,
                                                          size: 16),
                                                      Text(
                                                        'Ver',
                                                        style: TextStyle(
                                                            fontSize: 8),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                // Botón PDF Recibo
                                                FloatingActionButton(
                                                  heroTag: 'pdf$index',
                                                  onPressed: () {
                                                    FacturaPdfGenerator
                                                        .generateAndSharePDF(
                                                      context: context,
                                                      factura: documento,
                                                      services: servicios,
                                                      nombreCliente:
                                                          nombreCliente,
                                                      simboloMoneda:
                                                          data['moneda'] ==
                                                                  'Dólares'
                                                              ? '\$'
                                                              : 'Bs.',
                                                      clienteId: cedulaCliente,
                                                      esFacturado:
                                                          data['facturado'] ??
                                                              false,
                                                    );
                                                  },
                                                  mini: true,
                                                  backgroundColor: Colors.red,
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: const [
                                                      Icon(Icons.picture_as_pdf,
                                                          size: 16),
                                                      Text(
                                                        'PDF',
                                                        style: TextStyle(
                                                            fontSize: 8),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                // Botón Emitido
                                                if (!(data['facturado'] ??
                                                    false))
                                                  FloatingActionButton(
                                                    heroTag: 'emitido$index',
                                                    onPressed: () async {
                                                      try {
                                                        await documento
                                                            .reference
                                                            .update({
                                                          'facturado': true
                                                        });
                                                        ScaffoldMessenger.of(
                                                                context)
                                                            .showSnackBar(
                                                          const SnackBar(
                                                            content: Text(
                                                                'Recibo marcado como emitido'),
                                                            backgroundColor:
                                                                Colors.green,
                                                          ),
                                                        );
                                                        await _loadPresupuestos();
                                                      } catch (e) {
                                                        ScaffoldMessenger.of(
                                                                context)
                                                            .showSnackBar(
                                                          SnackBar(
                                                            content: Text(
                                                                'Error al marcar como emitido: $e'),
                                                            backgroundColor:
                                                                Colors.red,
                                                          ),
                                                        );
                                                      }
                                                    },
                                                    mini: true,
                                                    backgroundColor:
                                                        Colors.green,
                                                    child: Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: const [
                                                        Icon(
                                                            Icons
                                                                .check_circle_outline,
                                                            size: 16),
                                                        Text(
                                                          'Emitido',
                                                          style: TextStyle(
                                                              fontSize: 8),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      if (!esRecibo && _canEmitirFactura())
                                        Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceEvenly,
                                            children: [
                                              // Botón Ver
                                              FloatingActionButton(
                                                heroTag: 'ver$index',
                                                onPressed: () =>
                                                    _showServiceListModal(
                                                  context,
                                                  documento,
                                                  servicios,
                                                  nombreCliente,
                                                  cedulaCliente,
                                                ),
                                                mini: true,
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: const [
                                                    Icon(Icons.remove_red_eye,
                                                        size: 16),
                                                    Text(
                                                      'Ver',
                                                      style: TextStyle(
                                                          fontSize: 8),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              // Botón Revisar
                                              FloatingActionButton(
                                                heroTag: 'revisar$index',
                                                onPressed: () async {
                                                  try {
                                                    final presupuestoData =
                                                        documento.data() as Map<
                                                            String, dynamic>;
                                                    final String fullPath =
                                                        documento
                                                            .reference.path;
                                                    final result =
                                                        await Navigator
                                                            .pushNamed(
                                                      context,
                                                      '/recibo',
                                                      arguments: {
                                                        'presupuestoId':
                                                            documento.id,
                                                        'presupuestoPath':
                                                            fullPath,
                                                        'clienteId':
                                                            cedulaCliente,
                                                        'nombreCliente':
                                                            nombreCliente,
                                                        'servicios': servicios,
                                                        'moneda':
                                                            presupuestoData[
                                                                    'moneda'] ??
                                                                'Dólares',
                                                        'subtotal':
                                                            presupuestoData[
                                                                    'subtotal'] ??
                                                                0.0,
                                                        'iva': presupuestoData[
                                                                'iva'] ??
                                                            0.0,
                                                        'igtf': presupuestoData[
                                                                'igtf'] ??
                                                            0.0,
                                                        'total':
                                                            presupuestoData[
                                                                    'total'] ??
                                                                0.0,
                                                        'extras':
                                                            presupuestoData[
                                                                    'extras'] ??
                                                                [],
                                                        'aprovacion':
                                                            presupuestoData[
                                                                    'aprovacion'] ??
                                                                false,
                                                        'terminado':
                                                            presupuestoData[
                                                                    'terminado'] ??
                                                                false,
                                                      },
                                                    );
                                                    if (result == true) {
                                                      await _loadPresupuestos();
                                                    }
                                                  } catch (e) {
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      SnackBar(
                                                          content: Text(
                                                              'Error al cargar el recibo: $e')),
                                                    );
                                                  }
                                                },
                                                backgroundColor:
                                                    Theme.of(context)
                                                        .colorScheme
                                                        .secondary,
                                                mini: true,
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: const [
                                                    Icon(Icons.fact_check,
                                                        size: 16),
                                                    Text(
                                                      'Revisar',
                                                      style: TextStyle(
                                                          fontSize: 8),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Future<bool> hasPresupuestos() async {
    try {
      var snapshot =
          await FirebaseFirestore.instance.collectionGroup('presupuesto').get();
      return snapshot.docs.any((doc) {
        final data = doc.data();
        return data['aprovacion'] == true &&
            data['terminado'] == true &&
            !data.containsKey('facturado');
      });
    } catch (e) {
      debugPrint("Error al verificar presupuestos: $e");
      return false;
    }
  }

  Future<void> _loadPresupuestos() async {
    setState(() {
      isLoadingPresupuestos = true;
    });

    try {
      // Cargar presupuestos que no están facturados
      var presupuestosSnapshot =
          await FirebaseFirestore.instance.collectionGroup('presupuesto').get();
      var presupuestosDocs = presupuestosSnapshot.docs.where((doc) {
        final data = doc.data();
        return data['aprovacion'] == true &&
            data['terminado'] == true &&
            !(data['facturado'] ?? false);
      }).toList();

      // Cargar recibos que tienen facturado = false
      var recibosSnapshot =
          await FirebaseFirestore.instance.collectionGroup('factura').get();
      var recibosDocs = recibosSnapshot.docs
          .where((doc) => doc.data()['facturado'] == false)
          .toList();

      setState(() {
        presupuestos = [
          ...presupuestosDocs,
          ...recibosDocs,
        ];
        hasPendingApprovals = presupuestos.isNotEmpty;
      });
    } catch (e) {
      debugPrint("Error al cargar documentos: $e");
    } finally {
      setState(() {
        isLoadingPresupuestos = false;
      });
    }
  }

  void _showServiceListModal(BuildContext context, DocumentSnapshot presupuesto,
      List<FacturaService> servicios, String nombreCliente, String clienteId) {
    List<Service> servicesList = servicios
        .map((facturaService) => Service(
              id: facturaService.id,
              uniqueId: facturaService.uniqueId,
              name: facturaService.name,
              serial: facturaService.serial,
              serviceName: facturaService.serviceName,
              price: facturaService.price,
              currency: facturaService.currency,
              description: facturaService.description,
              bienId: facturaService.bienId,
            ))
        .toList();

    final simboloMoneda = presupuesto['moneda'] == 'Bolívares'
        ? 'Bs.'
        : presupuesto['moneda'] == 'Dólares'
            ? '\$'
            : '';

    ThermalPrinterManager.showPreview(
      context: context,
      presupuesto: presupuesto,
      services: servicesList,
      nombreCliente: nombreCliente,
      cedulaCliente: clienteId,
      simboloMoneda: simboloMoneda,
    );
  }

  Future<void> _getUserLevel() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();

      if (mounted) {
        setState(() {
          _userLevel = userDoc.data()?['nivel'] ?? 1;
        });
      }
    }
  }

  bool _canEmitirFactura() {
    return _userLevel == 3;
  }
}
