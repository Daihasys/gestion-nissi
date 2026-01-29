import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../servicios_fb/fb_presupuesto.dart';
import '../../../utils/factura_service_model.dart';
import '../../../utils/modales_recibo_presupuesto.dart';
import 'recibo_service_list_widget.dart';

class FacturaPage extends StatefulWidget {
  final String? initialClientId;
  final String? initialSelectedBienId;
  final String? initialSelectedServiceId;
  final double initialServicePrice;
  final String? initialSelectedCurrency;
  final String initialClientName;
  final List<FacturaService> initialSelectedServices;

  const FacturaPage({
    super.key,
    this.initialClientId,
    this.initialSelectedBienId,
    this.initialSelectedServiceId,
    this.initialServicePrice = 0.0,
    this.initialSelectedCurrency,
    this.initialClientName = '',
    this.initialSelectedServices = const [],
  });

  @override
  FacturaPageState createState() => FacturaPageState();
}

class FacturaPageState extends State<FacturaPage> {
  // Controllers
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _extraNameController = TextEditingController();
  final TextEditingController _extraPriceController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();

  // Services
  final BudgetService _budgetService = BudgetService();

  // State variables
  String? clientId;
  String? selectedBienId;
  String? selectedServiceId;
  String clientName = '';
  String? selectedCurrency;
  String? presupuestoId;
  String? presupuestoPath;

  // Lists
  List<DocumentSnapshot> clientes = [];
  List<DocumentSnapshot> tiposServicios = [];
  List<Map<String, dynamic>> bienes = [];
  List<Map<String, dynamic>> extras = [];
  List<FacturaService> selectedServices = [];
  List<String> currencies = ['Bolívares', 'Dólares'];

  // Numeric values
  double subtotal = 0.0;
  double tax = 0.0;
  double total = 0.0;
  double servicePrice = 0.0;

  // Boolean flags
  bool isClientSelectionDisabled = false;
  bool isCurrencySelectionDisabled = false;
  bool isLoadingBienes = false;
  bool isModalOpen = false;
  bool isSaving = false;
  bool? aprobacion;
  bool? terminado;

  // Other
  Map<String, dynamic>? args;

  @override
  void initState() {
    super.initState();
    _initializeSubtotal();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (args == null) {
      args =
          ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;

      if (args != null) {
        extras = List<Map<String, dynamic>>.from(args!['extras'] ?? []);
        presupuestoId = args!['presupuestoId'];
        presupuestoPath = args!['presupuestoPath'];
        clientId = args!['clienteId'];
        clientName = args!['nombreCliente'];
        selectedServices =
            (args!['servicios'] as List<FacturaService>).toList();
        selectedCurrency = args!['moneda'];
        subtotal = args!['subtotal'];
        tax = (args!['iva'] ?? 0.0) + (args!['igtf'] ?? 0.0);
        total = args!['total'];
        aprobacion = args!['aprovacion'];
        terminado = args!['terminado'];

        _loadData();
      }
    }
  }

  // Loading Methods
  Future<void> _loadData() async {
    try {
      var clienteSnapshot = await _budgetService.getClientes();
      setState(() {
        clientes = clienteSnapshot.docs;
      });

      var serviciosSnapshot = await _budgetService.getTipoServicios();
      setState(() {
        tiposServicios = serviciosSnapshot.docs;
      });

      if (clientId != null) {
        await _loadBienes(clientId!);
      }
    } catch (e) {
      debugPrint("Error al cargar datos: $e");
    }
  }

  Future<void> _loadBienes(String clientId) async {
    setState(() {
      isLoadingBienes = true;
    });

    try {
      var bienesSnapshot = await _budgetService.getBienes(clientId);
      bienes.clear();
      for (var bien in bienesSnapshot) {
        var tipoBienId = bien['tipoBienId'];

        if (tipoBienId != null) {
          var tipoBienSnapshot = await _budgetService.getTipoBien(tipoBienId);
          var tipoBienNombre = tipoBienSnapshot['nombre'];

          var bienData = bien.data() as Map<String, dynamic>?;

          if (bienData != null) {
            bienData['tipoBienNombre'] = tipoBienNombre;
            bienData['id'] = bien.id;
            bienes.add(bienData);
          }
        }
      }

      setState(() {
        isLoadingBienes = false;
      });
    } catch (e) {
      debugPrint("Error al cargar bienes: $e");
      setState(() {
        isLoadingBienes = false;
      });
    }
  }

  // Calculation Methods
  void _initializeSubtotal() {
    setState(() {
      subtotal =
          selectedServices.fold(0.0, (acc, service) => acc + service.price);
      _recalculateTaxesAndTotal();
    });
  }

  void _recalculateSubtotal() {
    setState(() {
      double serviciosTotal =
          selectedServices.fold(0.0, (acc, service) => acc + service.price);
      double extrasTotal =
          extras.fold(0.0, (acc, extra) => acc + (extra['price'] as double));
      subtotal = serviciosTotal + extrasTotal;
    });
  }

  void _recalculateTaxesAndTotal() {
    double iva = subtotal * 0.16;
    double igtf = selectedCurrency == 'Dólares' ? subtotal * 0.03 : 0.0;
    tax = iva + igtf;
    total = subtotal + tax;
  }

  // Action Methods
  void _removeService(String uniqueId) {
    setState(() {
      selectedServices.removeWhere((service) => service.uniqueId == uniqueId);
      if (selectedServices.isEmpty && extras.isEmpty) {
        isCurrencySelectionDisabled = false;
      }
      _recalculateSubtotal();
      _recalculateTaxesAndTotal();
    });
  }

  void _addExtra() {
    final String extraName = _extraNameController.text;
    final double extraPrice =
        double.tryParse(_extraPriceController.text) ?? 0.0;

    if (extraName.isNotEmpty && extraPrice > 0) {
      setState(() {
        extras.add({
          'name': extraName,
          'price': extraPrice,
        });
        _extraNameController.clear();
        _extraPriceController.clear();
        isCurrencySelectionDisabled = true;
        _recalculateSubtotal();
        _recalculateTaxesAndTotal();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Extra agregado exitosamente'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Por favor ingresa un nombre y un precio válido para el extra'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _handleAddService(BuildContext context) {
    if (selectedBienId == null ||
        selectedServiceId == null ||
        _priceController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Por favor completa todos los campos requeridos'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    try {
      servicePrice = double.tryParse(_priceController.text) ?? 0.0;
      if (servicePrice <= 0) throw Exception('Precio inválido');

      var servicio = tiposServicios.firstWhere(
        (servicio) => servicio.id == selectedServiceId,
        orElse: () => throw Exception('Servicio no encontrado'),
      );

      var bienSeleccionado = bienes.firstWhere(
        (bien) => bien['id'] == selectedBienId,
        orElse: () => throw Exception('Bien no encontrado'),
      );

      final newService = FacturaService(
        id: selectedServiceId!,
        uniqueId: const Uuid().v4(),
        name: bienSeleccionado['tipoBienNombre'],
        serial: bienSeleccionado['serial'],
        serviceName: servicio['nombre'],
        price: servicePrice,
        currency: selectedCurrency ?? 'Dólares',
        description: _descriptionController.text,
        bienId: selectedBienId!,
      );

      setState(() {
        selectedServices.add(newService);
        _priceController.clear();
        _descriptionController.clear();
        selectedBienId = null;
        selectedServiceId = null;
        servicePrice = 0.0;
        isCurrencySelectionDisabled = true;
        _recalculateSubtotal();
        _recalculateTaxesAndTotal();
      });

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Servicio agregado exitosamente'),
        backgroundColor: Colors.green,
      ));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Error al agregar el servicio: $e'),
        backgroundColor: Colors.red,
      ));
    }
  }

  Future<void> _saveBudgetAndInvoice() async {
    if (!mounted) return;

    setState(() {
      isSaving = true;
    });

    try {
      double iva = double.parse((subtotal * 0.16).toStringAsFixed(2));
      double igtf = selectedCurrency == 'Dólares'
          ? double.parse((subtotal * 0.03).toStringAsFixed(2))
          : 0.00;
      double total = double.parse((subtotal + iva + igtf).toStringAsFixed(2));

      List<Map<String, dynamic>> serviciosLimpios = selectedServices
          .map((service) => {
                'id': service.id,
                'uniqueId': service.uniqueId,
                'name': service.name,
                'serial': service.serial,
                'serviceName': service.serviceName,
                'price': service.price,
                'currency': service.currency,
                'description': service.description,
                'bienId': service.bienId,
              })
          .toList();

      Map<String, dynamic> factura = {
        'clienteId': clientId,
        'servicios': serviciosLimpios,
        'extras': extras,
        'subtotal': subtotal,
        'iva': iva,
        'igtf': igtf,
        'total': total,
        'moneda': selectedCurrency,
        'fechaEmision': Timestamp.now(),
        'presupuestoId': presupuestoId,
        'facturado': false,
      };

      // Usar la ruta completa del documento
      final docRef = FirebaseFirestore.instance.doc(presupuestoPath!);

      // Verificar si existe el documento
      final docSnapshot = await docRef.get();
      if (!docSnapshot.exists) {
        throw Exception(
            'No se encontró el presupuesto. Por favor, intente nuevamente.');
      }

      // Actualizar el presupuesto
      await docRef.update({
        'facturado': true,
        'fechaFacturacion': Timestamp.now(),
      });

      // Crear la factura en la colección correcta
      final clienteRef = docRef.parent.parent!;
      await clienteRef.collection('factura').add(factura);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Recibo guardado exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar el recibo: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // UI Methods
  void _showAddExtraModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: buildAddExtraModal(
            context,
            _extraNameController,
            _extraPriceController,
            () => _addExtra(),
          ),
        );
      },
    );
  }

  void _showAddServiceModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) => buildAddServiceModal(
        context,
        selectedBienId,
        selectedServiceId,
        bienes,
        tiposServicios,
        _priceController,
        _descriptionController,
        (String? newValue) => setState(() => selectedBienId = newValue),
        (String? newValue) => setState(() => selectedServiceId = newValue),
        () => _handleAddService(context),
      ),
    );
  }

  void _showSaveConfirmationDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          contentPadding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(15),
                    topRight: Radius.circular(15),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Flexible(
                      child: Text(
                        'Guardar Factura',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.save_outlined,
                      color: Theme.of(context).colorScheme.primary,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '¿Deseas guardar esta factura?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Esta acción guardará la factura en el sistema',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        FloatingActionButton(
                          heroTag: 'cancelarGuardado',
                          backgroundColor: Colors.grey,
                          onPressed: () => Navigator.of(context).pop(),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.close, color: Colors.white),
                              Text(
                                'Cancelar',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FloatingActionButton(
                          heroTag: 'confirmarGuardado',
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          onPressed: () {
                            Navigator.of(context).pop();
                            _saveBudgetAndInvoice();
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.save, color: Colors.white),
                              Text(
                                'Guardar',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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

  Widget buildExtrasList(
      List<Map<String, dynamic>> extras, String? selectedCurrency) {
    final currencySymbol = selectedCurrency == 'Bolívares' ? 'Bs.' : '\$';

    return extras.isEmpty
        ? const Center(
            child: Text('No hay extras agregados'),
          )
        : ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: extras.length,
            itemBuilder: (context, index) {
              final extra = extras[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.orange[50],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.add_circle_outline,
                              color: Colors.orange[700],
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  extra['name'],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.delete,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            onPressed: () {
                              setState(() {
                                extras.removeAt(index);
                                _recalculateSubtotal();
                                _recalculateTaxesAndTotal();
                              });
                            },
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green[50],
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              '$currencySymbol${extra['price'].toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.green[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
  }

  Widget _buildTotalRow(String label, double amount, String currencySymbol,
      {bool isBold = false}) {
    final style = TextStyle(
      fontSize: isBold ? 18 : 16,
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      color: isBold ? Theme.of(context).colorScheme.primary : null,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: style),
          const SizedBox(width: 4),
          Text(
            '$currencySymbol${amount.toStringAsFixed(2)}',
            style: style,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencySymbol = selectedCurrency == 'Bolívares' ? 'Bs.' : '\$';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/logo_blanco.png',
              height: 60,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 8),
            const Text(
              'Recibo',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        clientName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Text(
                      'Lista de Servicios',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  buildServiceList(
                      selectedServices, selectedCurrency, _removeService),
                  if (extras.isNotEmpty) ...[
                    Center(
                      child: Text(
                        'Extras',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    buildExtrasList(extras, selectedCurrency),
                  ],
                  Card(
                    elevation: 4,
                    margin: const EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'Resumen',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _buildTotalRow('Subtotal:', subtotal, currencySymbol),
                          _buildTotalRow(
                              'IVA (16%):',
                              double.parse(
                                  (subtotal * 0.16).toStringAsFixed(2)),
                              currencySymbol),
                          if (selectedCurrency == 'Dólares')
                            _buildTotalRow(
                                'IGTF (3%):',
                                double.parse(
                                    (subtotal * 0.03).toStringAsFixed(2)),
                                currencySymbol),
                          const Divider(thickness: 1),
                          _buildTotalRow('Total:', total, currencySymbol,
                              isBold: true),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: FloatingActionButton(
                        heroTag: 'guardarFactura',
                        onPressed: _showSaveConfirmationDialog,
                        backgroundColor:
                            Theme.of(context).colorScheme.secondary,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.save, color: Colors.white),
                            Text(
                              'Guardar',
                              style:
                                  TextStyle(fontSize: 10, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'agregarExtra',
            onPressed: () => _showAddExtraModal(),
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.add_circle_outline, color: Colors.white),
                Text(
                  'Extra',
                  style: TextStyle(fontSize: 10, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            heroTag: 'agregarServicio',
            onPressed: () => _showAddServiceModal(),
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.add, color: Colors.white),
                Text(
                  'Servicio',
                  style: TextStyle(fontSize: 10, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

class ServiciosModalContent extends StatelessWidget {
  final List<DocumentSnapshot> servicios;
  final Function(String) onSelect;
  final ScrollController controller;
  final bool isInnerModal;

  const ServiciosModalContent({
    super.key,
    required this.servicios,
    required this.onSelect,
    required this.controller,
    this.isInnerModal = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: controller,
      itemCount: servicios.length,
      itemBuilder: (context, index) {
        final servicio = servicios[index];
        return ListTile(
          title: Text(servicio['nombre'] ?? ''),
          onTap: () {
            onSelect(servicio.id);
            Navigator.pop(context);
          },
        );
      },
    );
  }
}
