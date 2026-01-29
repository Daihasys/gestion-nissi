import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/service_model.dart';
import 'package:intl/intl.dart';
import '../../servicios_fb/fb_historial.dart';
import '../../utils/factura_service_model.dart';
import '../../utils/historial_pdf_generator.dart';
import '../../utils/presupuesto_thermal_printer.dart';
import '../../utils/presupuesto_pdf_generator.dart';
import '../../utils/factura_pdf_generator.dart';
import '../../utils/factura_thermal_printer.dart';

class HistorialPage extends StatefulWidget {
  const HistorialPage({super.key});

  @override
  HistorialPageState createState() => HistorialPageState();
}

class HistorialPageState extends State<HistorialPage> {
  final HistorialFB _historialFB = HistorialFB();

  // Estados para los filtros
  String? selectedClientId;
  String? selectedClientName;
  String selectedTipoDocumento = 'Recibo'; // 'Recibo' o 'Presupuesto'
  bool? selectedEstado;

  // Estados para los datos
  List<DocumentSnapshot> documentos = [];
  List<DocumentSnapshot> clientes = [];
  bool isLoading = true;

  // Nuevos estados para el ordenamiento
  String ordenarPor = 'fecha'; // 'fecha' o 'cliente'
  bool ordenAscendente = false;

  // Agregar nuevos estados para el rango de fechas
  DateTimeRange? selectedDateRange;

  // Agregar el estado para la moneda al inicio de la clase
  String selectedMoneda = 'Todas'; // Moneda por defecto

  @override
  void initState() {
    super.initState();
    // Establecer estados iniciales
    selectedTipoDocumento = 'Recibo';
    selectedEstado = true; // Mostrar facturas emitidas
    ordenarPor = 'fecha';
    ordenAscendente = false; // Más nuevas primero
    selectedMoneda = 'Todas'; // Establecer moneda inicial

    _cargarUltimosRecibos();
    _cargarClientes();
  }

  Future<void> _cargarUltimosRecibos() async {
    setState(() => isLoading = true);
    try {
      List<DocumentSnapshot> docs;

      if (selectedTipoDocumento == 'Recibo') {
        if (selectedEstado ?? true) {
          // Cargar recibos emitidos (facturado = true)
          QuerySnapshot querySnapshot;
          if (selectedMoneda == 'Todas') {
            querySnapshot = await FirebaseFirestore.instance
                .collectionGroup('factura')
                .where('facturado', isEqualTo: true)
                .orderBy('fechaEmision', descending: true)
                .get();
          } else {
            querySnapshot = await FirebaseFirestore.instance
                .collectionGroup('factura')
                .where('facturado', isEqualTo: true)
                .where('moneda', isEqualTo: selectedMoneda)
                .orderBy('fechaEmision', descending: true)
                .get();
          }
          docs = querySnapshot.docs;
        } else {
          // Obtener todos los documentos
          QuerySnapshot allDocs;
          if (selectedMoneda == 'Todas') {
            allDocs = await FirebaseFirestore.instance
                .collectionGroup('factura')
                .orderBy('fechaEmision', descending: true)
                .get();
          } else {
            allDocs = await FirebaseFirestore.instance
                .collectionGroup('factura')
                .where('moneda', isEqualTo: selectedMoneda)
                .orderBy('fechaEmision', descending: true)
                .get();
          }

          docs = allDocs.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['facturado'] == false || !data.containsKey('facturado');
          }).toList();
        }
      } else {
        // Cargar presupuestos según el estado seleccionado (aprobado/rechazado)
        final QuerySnapshot querySnapshot = await FirebaseFirestore.instance
            .collectionGroup('presupuesto')
            .where('aprovacion', isEqualTo: selectedEstado ?? true)
            .orderBy('fechaCreacion', descending: true)
            .get();
        docs = querySnapshot.docs;
      }

      setState(() {
        // Si hay una moneda seleccionada, filtrar los resultados
        if (selectedMoneda != 'Todas') {
          documentos = docs
              .where((doc) =>
                  (doc.data() as Map<String, dynamic>)['moneda'] ==
                  selectedMoneda)
              .toList();
        } else {
          documentos = docs;
        }
        isLoading = false;
      });
      _ordenarDocumentos();
    } catch (e) {
      setState(() => isLoading = false);
      throw Exception('Error al cargar recibos: $e');
    }
  }

  Future<void> _cargarClientes() async {
    try {
      final clientesData = await _historialFB.cargarTodosLosClientes();
      setState(() => clientes = clientesData);
    } catch (e) {
      throw Exception('Error al cargar clientes: $e');
    }
  }

  Future<void> _aplicarFiltros() async {
    if (selectedClientId == null) return;

    setState(() => isLoading = true);
    try {
      List<DocumentSnapshot> docs;

      if (selectedTipoDocumento == 'Recibo') {
        if (selectedEstado ?? true) {
          // Filtrar recibos emitidos (facturado = true)
          QuerySnapshot querySnapshot;
          if (selectedMoneda == 'Todas') {
            querySnapshot = await FirebaseFirestore.instance
                .collection('cliente')
                .doc(selectedClientId)
                .collection('factura')
                .where('facturado', isEqualTo: true)
                .orderBy('fechaEmision', descending: true)
                .get();
          } else {
            querySnapshot = await FirebaseFirestore.instance
                .collection('cliente')
                .doc(selectedClientId)
                .collection('factura')
                .where('facturado', isEqualTo: true)
                .where('moneda', isEqualTo: selectedMoneda)
                .orderBy('fechaEmision', descending: true)
                .get();
          }
          docs = querySnapshot.docs;
        } else {
          // Obtener todos los documentos
          QuerySnapshot allDocs;
          if (selectedMoneda == 'Todas') {
            allDocs = await FirebaseFirestore.instance
                .collection('cliente')
                .doc(selectedClientId)
                .collection('factura')
                .orderBy('fechaEmision', descending: true)
                .get();
          } else {
            allDocs = await FirebaseFirestore.instance
                .collection('cliente')
                .doc(selectedClientId)
                .collection('factura')
                .where('moneda', isEqualTo: selectedMoneda)
                .orderBy('fechaEmision', descending: true)
                .get();
          }

          // Filtrar en memoria los documentos donde facturado = false o el campo no existe
          docs = allDocs.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['facturado'] == false || !data.containsKey('facturado');
          }).toList();
        }
      } else {
        // Filtrar presupuestos por cliente y estado (aprovacion)
        QuerySnapshot querySnapshot;
        if (selectedMoneda == 'Todas') {
          querySnapshot = await FirebaseFirestore.instance
              .collection('cliente')
              .doc(selectedClientId)
              .collection('presupuesto')
              .where('aprovacion', isEqualTo: selectedEstado ?? true)
              .orderBy('fechaCreacion', descending: true)
              .get();
        } else {
          querySnapshot = await FirebaseFirestore.instance
              .collection('cliente')
              .doc(selectedClientId)
              .collection('presupuesto')
              .where('aprovacion', isEqualTo: selectedEstado ?? true)
              .where('moneda', isEqualTo: selectedMoneda)
              .orderBy('fechaCreacion', descending: true)
              .get();
        }
        docs = querySnapshot.docs;
      }

      setState(() => documentos = docs);
      _ordenarDocumentos();
    } catch (e) {
      throw Exception('Error al aplicar filtros: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  // Nueva función para manejar el ordenamiento
  void _ordenarDocumentos() {
    setState(() {
      documentos.sort((a, b) {
        if (ordenarPor == 'fecha') {
          final fechaField = selectedTipoDocumento == 'Recibo'
              ? 'fechaEmision'
              : 'fechaCreacion';
          final fechaA =
              (a.data() as Map<String, dynamic>)[fechaField] as Timestamp;
          final fechaB =
              (b.data() as Map<String, dynamic>)[fechaField] as Timestamp;
          return ordenAscendente
              ? fechaA.compareTo(fechaB)
              : fechaB.compareTo(fechaA);
        } else {
          // Ordenar por nombre de cliente
          final clienteIdA = a.reference.parent.parent?.id ?? '';
          final clienteIdB = b.reference.parent.parent?.id ?? '';
          final clienteA =
              clientes.firstWhere((c) => c.id == clienteIdA)['name'] as String;
          final clienteB =
              clientes.firstWhere((c) => c.id == clienteIdB)['name'] as String;
          return ordenAscendente
              ? clienteA.compareTo(clienteB)
              : clienteB.compareTo(clienteA);
        }
      });
    });
  }

  // Agregar el método para generar PDF
  Future<void> _generarPDF() async {
    await HistorialPdfGenerator.generateAndSharePDF(
      context: context,
      documentos: documentos,
      clientes: clientes,
      tipoDocumento: selectedTipoDocumento,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(kToolbarHeight + 20),
        child: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
            onPressed: () => Navigator.pop(context),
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
                const Expanded(
                  child: Text(
                    'Historial',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 24.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
          automaticallyImplyLeading: false,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Barra de ordenamiento mejorada
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                border: Border(
                  bottom: BorderSide(
                    color: Colors.grey[300]!,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  // Selector de campo con icono
                  Expanded(
                    child: Container(
                      height: 40, // Altura fija más pequeña
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.primary,
                          width: 1,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: ordenarPor,
                          isExpanded: true,
                          icon: Icon(
                            Icons.sort,
                            color: Theme.of(context).colorScheme.primary,
                            size: 20, // Icono más pequeño
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'fecha',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today,
                                    size: 16, // Icono más pequeño
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text('Ordenar por Fecha',
                                      style: TextStyle(fontSize: 10)),
                                ],
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'cliente',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.person_outline,
                                    size: 16, // Icono más pequeño
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text('Ordenar por Cliente',
                                      style: TextStyle(fontSize: 10)),
                                ],
                              ),
                            ),
                          ],
                          onChanged: (String? value) {
                            if (value != null) {
                              setState(() {
                                ordenarPor = value;
                              });
                              _ordenarDocumentos();
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Botón de dirección
                  Container(
                    height: 40, // Altura fija más pequeña
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: IconButton(
                      icon: Icon(
                        ordenAscendente
                            ? Icons.arrow_upward
                            : Icons.arrow_downward,
                        color: Theme.of(context).colorScheme.primary,
                        size: 20, // Icono más pequeño
                      ),
                      onPressed: () {
                        setState(() {
                          ordenAscendente = !ordenAscendente;
                        });
                        _ordenarDocumentos();
                      },
                      tooltip: ordenAscendente
                          ? 'Orden Ascendente'
                          : 'Orden Descendente',
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Botón de PDF
                  Container(
                    height: 40, // Altura fija ms pequeña
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.picture_as_pdf,
                        color: Theme.of(context).colorScheme.primary,
                        size: 20, // Icono más pequeño
                      ),
                      onPressed: _generarPDF,
                      tooltip: 'Generar PDF',
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Botón de limpiar
                  Container(
                    height: 40, // Altura fija más pequeña
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.refresh,
                        color: Colors.red,
                        size: 20, // Icono más pequeño
                      ),
                      onPressed: () {
                        setState(() {
                          selectedClientId = null;
                          selectedClientName = null;
                          selectedTipoDocumento = 'Recibo';
                          selectedEstado = true;
                          ordenarPor = 'fecha';
                          ordenAscendente = false;
                          selectedDateRange = null;
                          selectedMoneda =
                              'Todas'; // Agregar reinicio de moneda
                        });
                        _cargarUltimosRecibos();
                      },
                      tooltip: 'Restaurar Vista Inicial',
                    ),
                  ),
                ],
              ),
            ),
            // Agregar selector de rango de fechas
            _buildFiltroFechas(),
            // Lista de documentos
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildListaDocumentos(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        height: 70, // Altura fija para la barra inferior
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildBottomBarButton(
              icon: selectedTipoDocumento == 'Recibo'
                  ? Icons.receipt_long
                  : Icons.attach_money,
              label: selectedTipoDocumento == 'Recibo' ? 'Recibo' : 'Presup.',
              onPressed: () {
                setState(() {
                  selectedTipoDocumento = selectedTipoDocumento == 'Recibo'
                      ? 'Presupuesto'
                      : 'Recibo';
                  // Restablecer el estado según el tipo de documento
                  selectedEstado = true;
                });
                _cargarUltimosRecibos();
              },
            ),
            _buildBottomBarButton(
              icon: selectedTipoDocumento == 'Recibo'
                  ? (selectedEstado ?? true
                      ? Icons.check_circle_outline
                      : Icons.cancel_outlined)
                  : (selectedEstado ?? true
                      ? Icons.thumb_up_outlined
                      : Icons.thumb_down_outlined),
              label: selectedTipoDocumento == 'Recibo'
                  ? (selectedEstado ?? true ? 'Emitido' : 'No Emitido')
                  : (selectedEstado ?? true ? 'Aprobado' : 'Rechazado'),
              onPressed: () {
                setState(() {
                  selectedEstado = !(selectedEstado ?? true);
                });
                _cargarUltimosRecibos();
              },
            ),
            _buildBottomBarButton(
              icon: Icons.person_outline,
              label: 'Cliente',
              onPressed: () async {
                // Mostrar diálogo de selección de cliente
                final cliente = await showDialog<Map<String, String>>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Seleccionar Cliente'),
                    content: SizedBox(
                      width: double.maxFinite,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: clientes.length,
                        itemBuilder: (context, index) {
                          final cliente = clientes[index];
                          return ListTile(
                            title: Text(cliente['name'] as String),
                            onTap: () {
                              Navigator.pop(context, {
                                'id': cliente.id,
                                'name': cliente['name'] as String,
                              });
                            },
                          );
                        },
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancelar'),
                      ),
                    ],
                  ),
                );

                if (cliente != null) {
                  setState(() {
                    selectedClientId = cliente['id'];
                    selectedClientName = cliente['name'];
                  });
                  _aplicarFiltros();
                }
              },
            ),
            _buildBottomBarButton(
              customIcon: selectedMoneda == 'Todas'
                  ? const Icon(Icons.currency_exchange)
                  : selectedMoneda == 'Dólares'
                      ? const Icon(Icons.attach_money_outlined)
                      : Image.asset(
                          'assets/bolivar.png',
                          width: 24,
                          height: 24,
                          color: Theme.of(context).colorScheme.primary,
                        ),
              label: selectedMoneda == 'Todas'
                  ? 'Todas'
                  : selectedMoneda == 'Dólares'
                      ? 'Divisas'
                      : 'Bolivares',
              onPressed: () {
                setState(() {
                  if (selectedMoneda == 'Todas') {
                    selectedMoneda = 'Dólares';
                  } else if (selectedMoneda == 'Dólares') {
                    selectedMoneda = 'Bolívares';
                  } else {
                    selectedMoneda = 'Todas';
                  }
                });
                if (selectedClientId != null) {
                  _aplicarFiltros();
                } else {
                  _cargarUltimosRecibos();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // Nuevo método para construir los botones de la barra inferior
  Widget _buildBottomBarButton({
    IconData? icon,
    Widget? customIcon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Flexible(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                customIcon ??
                    Icon(
                      icon,
                      color: Theme.of(context).colorScheme.primary,
                      size: 24,
                    ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildListaDocumentos() {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: documentos.length,
      itemBuilder: (context, index) {
        final doc = documentos[index];
        final data = doc.data() as Map<String, dynamic>;
        final fechaField = selectedTipoDocumento == 'Recibo'
            ? 'fechaEmision'
            : 'fechaCreacion';
        final Timestamp? fechaTimestamp = data[fechaField] as Timestamp?;
        final DateTime fecha = fechaTimestamp?.toDate() ?? DateTime.now();
        final formattedDate = DateFormat('dd/MM/yyyy HH:mm').format(fecha);

        // Obtener el ID del cliente desde la referencia del documento padre
        final String clienteRefId = doc.reference.parent.parent?.id ?? '';

        // Obtener el ID del cliente desde Firestore
        Future<String> getClienteId() async {
          try {
            final clienteDoc = await FirebaseFirestore.instance
                .collection('cliente')
                .doc(clienteRefId)
                .get();
            return clienteDoc.data()?['id'] ?? '';
          } catch (e) {
            print('Error al obtener ID del cliente: $e');
            return '';
          }
        }

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              // Contenido principal
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FutureBuilder<String>(
                        future: _historialFB.obtenerNombreCliente(clienteRefId),
                        builder: (context, snapshot) {
                          return Text(
                            snapshot.data ?? 'Cargando...',
                            style: const TextStyle(fontSize: 14),
                          );
                        },
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${data['moneda'] == 'Dólares' ? '\$' : 'Bs'} ${data['total']?.toStringAsFixed(2) ?? '0.00'}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Columna de iconos
              Container(
                width: 40,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: Colors.grey.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    if (selectedTipoDocumento == 'Presupuesto' &&
                        data.containsKey('aprovacion') &&
                        data['aprovacion'] == false)
                      IconButton(
                        icon: const Icon(Icons.undo,
                            color: Colors.orange, size: 20),
                        onPressed: () async {
                          final confirmar = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Confirmar devolución'),
                              content: const Text(
                                  '¿Está seguro de devolver este presupuesto a pendiente?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancelar'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Devolver'),
                                ),
                              ],
                            ),
                          );

                          if (confirmar == true) {
                            try {
                              await doc.reference.update({
                                'aprovacion': FieldValue.delete(),
                              });
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Presupuesto devuelto a pendiente'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              _cargarUltimosRecibos();
                            } catch (e) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Error al devolver: ${e.toString()}'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minHeight: 36,
                          minWidth: 36,
                        ),
                        tooltip: 'Devolver a pendiente',
                      ),
                    IconButton(
                      icon: const Icon(Icons.picture_as_pdf,
                          color: Colors.red, size: 20),
                      onPressed: () async {
                        if (!mounted) return;
                        final clienteId = await getClienteId();

                        if (selectedTipoDocumento == 'Recibo') {
                          final List<FacturaService> servicios =
                              (data['servicios'] as List? ?? [])
                                  .map((servicio) =>
                                      FacturaService.fromMap(servicio))
                                  .toList();

                          await FacturaPdfGenerator.generateAndSharePDF(
                            context: context,
                            factura: doc,
                            services: servicios,
                            nombreCliente: await _historialFB
                                .obtenerNombreCliente(clienteRefId),
                            simboloMoneda:
                                data['moneda'] == 'Dólares' ? '\$' : 'Bs',
                            clienteId: clienteId,
                            esFacturado: data['facturado'] ?? false,
                          );
                        } else {
                          final List<Service> servicios =
                              (data['servicios'] as List? ?? [])
                                  .map((servicio) => Service.fromMap(servicio))
                                  .toList();

                          await PresupuestoPdfGenerator.generateAndSharePDF(
                            context: context,
                            presupuesto: doc,
                            services: servicios,
                            nombreCliente: await _historialFB
                                .obtenerNombreCliente(clienteRefId),
                            cedulaCliente: clienteId,
                            simboloMoneda:
                                data['moneda'] == 'Dólares' ? '\$' : 'Bs',
                          );
                        }
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minHeight: 36,
                        minWidth: 36,
                      ),
                      tooltip: 'Generar PDF',
                    ),
                    IconButton(
                      icon: const Icon(Icons.receipt_long,
                          color: Colors.blue, size: 20),
                      onPressed: () async {
                        if (!mounted) return;
                        final clienteId = await getClienteId();

                        if (selectedTipoDocumento == 'Recibo') {
                          final List<FacturaService> servicios =
                              (data['servicios'] as List? ?? [])
                                  .map((servicio) =>
                                      FacturaService.fromMap(servicio))
                                  .toList();

                          await FacturaThermalPrinter.showPrintPreview(
                            context: context,
                            factura: doc,
                            services: servicios,
                            nombreCliente: await _historialFB
                                .obtenerNombreCliente(clienteRefId),
                            simboloMoneda:
                                data['moneda'] == 'Dólares' ? '\$' : 'Bs',
                            clienteId: clienteId,
                          );
                        } else {
                          final List<Service> servicios =
                              (data['servicios'] as List? ?? [])
                                  .map((servicio) => Service.fromMap(servicio))
                                  .toList();

                          if (!mounted) return;

                          await ThermalPrinterManager.showPreview(
                            context: context,
                            presupuesto: doc,
                            services: servicios,
                            nombreCliente: await _historialFB
                                .obtenerNombreCliente(clienteRefId),
                            cedulaCliente: clienteId,
                            simboloMoneda:
                                data['moneda'] == 'Dólares' ? '\$' : 'Bs',
                          );
                        }
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minHeight: 36,
                        minWidth: 36,
                      ),
                      tooltip: 'Imprimir recibo',
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Modificar el widget de la barra de filtros
  Widget _buildFiltroFechas() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(
          bottom: BorderSide(
            color: Colors.grey[300]!,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Campo de fecha inicial
          Expanded(
            child: InkWell(
              onTap: () => _seleccionarFecha(true),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.5),
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        selectedDateRange?.start != null
                            ? DateFormat('dd/MM/yyyy')
                                .format(selectedDateRange!.start)
                            : 'Fecha inicial',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Separador
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Icon(
              Icons.arrow_forward,
              color: Theme.of(context).colorScheme.primary,
              size: 20,
            ),
          ),
          // Campo de fecha final
          Expanded(
            child: InkWell(
              onTap: () => _seleccionarFecha(false),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.5),
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        selectedDateRange?.end != null
                            ? DateFormat('dd/MM/yyyy')
                                .format(selectedDateRange!.end)
                            : 'Fecha final',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Método para seleccionar una fecha individual
  Future<void> _seleccionarFecha(bool esInicial) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: esInicial
          ? selectedDateRange?.start ?? DateTime.now()
          : selectedDateRange?.end ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: Theme.of(context).colorScheme.primary,
                  onPrimary: Colors.white,
                ),
            iconTheme: IconThemeData(
              color: Theme.of(context).colorScheme.primary,
            ),
            // Personalizar los iconos del selector
            iconButtonTheme: IconButtonThemeData(
              style: ButtonStyle(
                iconSize: WidgetStateProperty.all(24.0),
              ),
            ),
          ),
          child: Container(
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                alwaysUse24HourFormat: true,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 400,
                      maxHeight: 600,
                    ),
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        iconTheme: IconThemeData(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        // Personalizar los iconos de navegación
                        navigationRailTheme: NavigationRailThemeData(
                          selectedIconTheme: IconThemeData(
                            color: Theme.of(context).colorScheme.primary,
                            size: 24,
                          ),
                          unselectedIconTheme: IconThemeData(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withOpacity(0.5),
                            size: 24,
                          ),
                        ),
                      ),
                      child: child!,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      // Personalizar los iconos de los botones de navegación
      keyboardType: TextInputType.none,
      // Cambiar el texto de los botones
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      helpText:
          esInicial ? 'Seleccionar fecha inicial' : 'Seleccionar fecha final',
      errorFormatText: 'Formato de fecha inválido',
      errorInvalidText: 'Fecha inválida',
      fieldHintText: 'dd/mm/aaaa',
      fieldLabelText: 'Ingrese la fecha',
    );

    if (picked != null) {
      setState(() {
        if (esInicial) {
          selectedDateRange = DateTimeRange(
            start: picked,
            end: selectedDateRange?.end ?? DateTime.now(),
          );
        } else {
          selectedDateRange = DateTimeRange(
            start: selectedDateRange?.start ?? picked,
            end: picked,
          );
        }
      });

      // Solo aplicar filtros si ambas fechas están seleccionadas
      if (selectedDateRange?.start != null && selectedDateRange?.end != null) {
        // Validar que la fecha inicial no sea posterior a la final
        if (selectedDateRange!.start.isAfter(selectedDateRange!.end)) {
          setState(() {
            selectedDateRange = DateTimeRange(
              start: selectedDateRange!.end,
              end: selectedDateRange!.start,
            );
          });
        }
        _aplicarFiltros();
      }
    }
  }
}
