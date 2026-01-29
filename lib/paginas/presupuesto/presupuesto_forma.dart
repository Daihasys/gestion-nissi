import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../servicios_fb/fb_presupuesto.dart';
import '../../utils/service_model.dart';
import '../../utils/modales_recibo_presupuesto.dart';
import 'service_list_widget.dart';

class BudgetForm extends StatefulWidget {
  final DocumentSnapshot? presupuesto;
  final bool isEditing;

  const BudgetForm({super.key})
      : presupuesto = null,
        isEditing = false;

  const BudgetForm.editar({
    super.key,
    required DocumentSnapshot this.presupuesto,
  }) : isEditing = true;

  @override
  BudgetFormState createState() => BudgetFormState();
}

class BudgetFormState extends State<BudgetForm> {
  String? clientId;
  String? selectedBienId;
  String? selectedServiceId;
  String clientName = '';
  List<Service> selectedServices = [];
  double subtotal = 0.0;
  double tax = 0.0;
  double total = 0.0;
  double servicePrice = 0.0;
  String? selectedCurrency;
  final BudgetService _budgetService = BudgetService();
  List<DocumentSnapshot> clientes = [];
  List<DocumentSnapshot> tiposServicios = [];
  List<Map<String, dynamic>> bienes = [];
  List<String> currencies = ['Bolívares', 'Dólares'];
  final TextEditingController _priceController = TextEditingController();
  bool isClientSelectionDisabled = false;
  bool isCurrencySelectionDisabled =
      false; // Nueva variable para controlar la selección de moneda
  final TextEditingController _descriptionController =
      TextEditingController(); // Controlador para la descripción
  bool isLoadingBienes =
      false; // Variable booleana para controlar el estado de carga
  List<Map<String, dynamic>> extras = [];
  final TextEditingController _extraNameController = TextEditingController();
  final TextEditingController _extraPriceController = TextEditingController();
  bool isModalOpen = false;

  String? _currentUserId;
  String? _currentUserName;

  @override
  void initState() {
    super.initState();
    selectedCurrency = 'Bolívares';
    _loadData();
    _loadUserData();
    if (widget.isEditing) {
      _cargarDatosPresupuesto();
    }
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      if (mounted) {
        setState(() {
          _currentUserId = user.uid;
          _currentUserName = userDoc.data()?['nombre'] ?? 'Usuario desconocido';
        });
      }
    }
  }

  void _cargarDatosPresupuesto() {
    if (widget.presupuesto == null) return;

    final data = widget.presupuesto!.data() as Map<String, dynamic>;
    setState(() {
      // Cargar servicios
      selectedServices = (data['servicios'] as List).map((serviceData) {
        return Service.fromMap(serviceData as Map<String, dynamic>);
      }).toList();

      // Cargar extras
      extras = List<Map<String, dynamic>>.from(data['extras'] ?? []);

      // Cargar moneda
      selectedCurrency = data['moneda'] ?? 'Bolívares';

      // Cargar totales
      subtotal = data['subtotal'] ?? 0.0;
      tax = (data['iva'] ?? 0.0) + (data['igtf'] ?? 0.0);
      total = data['total'] ?? 0.0;

      // Bloquear selección de cliente y moneda
      isClientSelectionDisabled = true;
      isCurrencySelectionDisabled = true;

      // Obtener ID del cliente
      clientId = widget.presupuesto!.reference.parent.parent?.id;
    });

    if (clientId != null) {
      _loadBienes(clientId!);
    }
  }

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
      isLoadingBienes =
          true; // Variable booleana para controlar el estado de carga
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
            bienData['id'] = bien.id; // Agrega el ID del bien
            bienes.add(bienData);
          }
        }
      }

      setState(() {
        selectedBienId = null; // Limpiar selección de bienes
        isLoadingBienes = false; // Ocultar el indicador de carga
      });
    } catch (e) {
      debugPrint("Error al cargar bienes: $e");
      setState(() {
        isLoadingBienes = false; // Ocultar el indicador de carga
      });
    }
  }

  void _addService() {
    double price;
    try {
      price = double.parse(_priceController.text.replaceAll(',', '.'));
      price = double.parse(price.toStringAsFixed(2));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor ingrese un precio válido'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (selectedBienId == null || selectedServiceId == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Por favor selecciona un bien, un servicio y un precio válido'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    if (selectedCurrency == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Por favor selecciona una moneda'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    var servicio = tiposServicios
        .firstWhere((servicio) => servicio.id == selectedServiceId);
    var bien = bienes.firstWhere((bien) => bien['id'] == selectedBienId);

    setState(() {
      var uniqueId = const Uuid().v4();

      selectedServices.add(Service(
        id: selectedServiceId!,
        uniqueId: uniqueId,
        name: bien['tipoBienNombre'] ?? 'Nombre no disponible',
        serial: bien['serial'] ?? 'Serial no disponible',
        serviceName: servicio['nombre'] ?? 'Servicio no disponible',
        price: price,
        currency: selectedCurrency!,
        description: _descriptionController.text,
        bienId: selectedBienId!,
      ));

      subtotal = double.parse((subtotal + price).toStringAsFixed(2));
      double iva = double.parse((subtotal * 0.16).toStringAsFixed(2));
      double igtf = selectedCurrency == 'Dólares'
          ? double.parse((subtotal * 0.03).toStringAsFixed(2))
          : 0.00;
      tax = double.parse((iva + igtf).toStringAsFixed(2));
      total = double.parse((subtotal + tax).toStringAsFixed(2));

      selectedBienId = null;
      selectedServiceId = null;
      _priceController.clear();
      _descriptionController.clear();
      isClientSelectionDisabled = true;
      isCurrencySelectionDisabled = true;
    });

    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text(
        'Servicio agregado exitosamente',
        style: TextStyle(color: Colors.white),
      ),
      backgroundColor: Colors.green,
      duration: const Duration(seconds: 2),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(10),
        ),
      ),
    ));
  }

  Future<void> _saveBudgetToFirestore() async {
    if (!mounted) return;
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    if (clientId == null || selectedServices.isEmpty) {
      scaffoldMessenger.showSnackBar(const SnackBar(
        content: Text(
            'Selecciona un cliente y agrega al menos un servicio antes de guardar'),
      ));
      return;
    }

    if (_currentUserId == null || _currentUserName == null) {
      scaffoldMessenger.showSnackBar(const SnackBar(
        content: Text('Error de autenticación. No se puede guardar.'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    double iva = double.parse((subtotal * 0.16).toStringAsFixed(2));
    double igtf = selectedCurrency == 'Dólares'
        ? double.parse((subtotal * 0.03).toStringAsFixed(2))
        : 0.00;

    Map<String, dynamic> presupuesto = {
      'servicios': selectedServices.map((service) => service.toJson()).toList(),
      'extras': extras,
      'subtotal': double.parse(subtotal.toStringAsFixed(2)),
      'iva': iva,
      'igtf': igtf,
      'total': double.parse(total.toStringAsFixed(2)),
      'moneda': selectedCurrency,
      'fechaCreacion': widget.isEditing ? (widget.presupuesto!['fechaCreacion'] as Timestamp).toDate() : DateTime.now(),
    };

    try {
      if (widget.isEditing) {
        await _budgetService.updatePresupuesto(
          clientId!,
          widget.presupuesto!.id,
          presupuesto,
          currentUserId: _currentUserId!,
          currentUserName: _currentUserName!,
        );
      } else {
        await _budgetService.savePresupuesto(
          clientId!,
          presupuesto,
          currentUserId: _currentUserId!,
          currentUserName: _currentUserName!,
        );
      }
      if (!mounted) return;
      scaffoldMessenger.showSnackBar(const SnackBar(
        content: Text('Presupuesto guardado exitosamente'),
        backgroundColor: Colors.green,
      ));
      _resetForm();
    } catch (e) {
      debugPrint("Error al guardar el presupuesto: $e");
      if (!mounted) return;
      scaffoldMessenger.showSnackBar(const SnackBar(
        content: Text('Error al guardar el presupuesto'),
        backgroundColor: Colors.red,
      ));
    }
  }

  void _resetForm() {
    setState(() {
      clientId = null;
      selectedBienId = null;
      selectedServiceId = null;
      clientName = '';
      selectedServices = [];
      subtotal = 0.0;
      tax = 0.0;
      total = 0.0;
      servicePrice = 0.0;
      selectedCurrency = null;
      extras = [];
      _priceController.clear();
      _descriptionController.clear();
      _extraNameController.clear();
      _extraPriceController.clear();
      isClientSelectionDisabled = false;
      isCurrencySelectionDisabled = false;
      bienes = [];
    });
  }

  Widget _buildTotalsCard() {
    final currencySymbol = selectedCurrency == 'Bolívares' ? 'Bs.' : '\$';

    return Card(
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
            _buildTotalRow('IVA (16%):', subtotal * 0.16, currencySymbol),
            if (selectedCurrency == 'Dólares')
              _buildTotalRow('IGTF (3%):', subtotal * 0.03, currencySymbol),
            const Divider(thickness: 1),
            _buildTotalRow('Total:', total, currencySymbol, isBold: true),
          ],
        ),
      ),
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
          Text(
            '$currencySymbol ${amount.toStringAsFixed(2)}',
            style: style,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
              'Presupuesto',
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
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildModalClientes(
                    context,
                    clientes,
                    clientId,
                    (String selectedClientId) {
                      setState(() {
                        clientId = selectedClientId;
                        clientName = clientes.firstWhere((cliente) =>
                            cliente.id == selectedClientId)['name'];
                      });
                      _loadBienes(selectedClientId);
                    },
                    isClientSelectionDisabled,
                    enableCondition: (DocumentSnapshot? _) =>
                        selectedServices.isEmpty && extras.isEmpty,
                  ),
                  if (selectedServices.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Text(
                              'Lista de Servicios',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                          buildServiceList(selectedServices, selectedCurrency,
                              (serviceId) {
                            _removeService(serviceId);
                          }),
                        ],
                      ),
                    ),
                  if (extras.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Text(
                              'Lista de Extras',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                          buildExtrasList(extras, selectedCurrency),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: _buildTotalsCard(),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: FloatingActionButton(
                        heroTag: 'guardarPresupuesto',
                        onPressed: () => _showSaveConfirmationDialog(),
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
            heroTag: 'cambiarMoneda',
            onPressed: isCurrencySelectionDisabled
                ? null
                : () {
                    setState(() {
                      selectedCurrency = selectedCurrency == 'Dólares'
                          ? 'Bolívares'
                          : 'Dólares';
                    });
                  },
            backgroundColor: isCurrencySelectionDisabled
                ? Colors.grey
                : Theme.of(context).colorScheme.secondary,
            child: Text(
              selectedCurrency == 'Dólares' ? '\$' : 'Bs.',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),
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
            onPressed: _showAddServiceModal,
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
    );
  }

  void _removeService(String uniqueId) {
    setState(() {
      int indexToRemove = selectedServices
          .indexWhere((service) => service.uniqueId == uniqueId);
      if (indexToRemove != -1) {
        subtotal = double.parse(
            (subtotal - selectedServices[indexToRemove].price)
                .toStringAsFixed(2));
        double iva = double.parse((subtotal * 0.16).toStringAsFixed(2));
        double igtf = selectedCurrency == 'Dólares'
            ? double.parse((subtotal * 0.03).toStringAsFixed(2))
            : 0.00;
        tax = double.parse((iva + igtf).toStringAsFixed(2));
        total = double.parse((subtotal + tax).toStringAsFixed(2));
        selectedServices.removeAt(indexToRemove);
        if (selectedServices.isEmpty && extras.isEmpty) {
          isCurrencySelectionDisabled = false;
        }
        _recalculateSubtotal();
        _recalculateTaxesAndTotal();
      }
    });
  }

  void _showAddExtraModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: buildAddExtraModal(
            context,
            _extraNameController,
            _extraPriceController,
            _addExtra,
          ),
        );
      },
    ).then((_) {
      setState(() {
        isModalOpen = false;
      });
      Future.delayed(const Duration(milliseconds: 50), () {
        _recalculateSubtotal();
        _recalculateTaxesAndTotal();
      });
    });
  }

  void _addExtra() {
    double extraPrice;
    try {
      extraPrice =
          double.parse(_extraPriceController.text.replaceAll(',', '.'));
      extraPrice = double.parse(extraPrice.toStringAsFixed(2));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor ingrese un precio válido'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    final String extraName = _extraNameController.text;

    if (extraName.isNotEmpty && extraPrice > 0) {
      setState(() {
        extras.add({'name': extraName, 'price': extraPrice});
        _extraNameController.clear();
        _extraPriceController.clear();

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

  Widget buildExtrasList(
      List<Map<String, dynamic>> extras, String? selectedCurrency) {
    final currencySymbol = selectedCurrency == 'Bolívares'
        ? 'Bs.'
        : selectedCurrency == 'Dólares'
            ? '\$'
            : '';

    return extras.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Icon(
                    Icons.add_circle_outline,
                    size: 48,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No hay extras agregados',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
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
                          // Icono del extra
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
                          // Información principal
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
                          // Botón de eliminar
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

  void _recalculateSubtotal() {
    double serviciosTotal = double.parse(selectedServices
        .fold(0.0, (acc, service) => acc + service.price)
        .toStringAsFixed(2));

    double extrasTotal = double.parse(extras
        .fold(0.0, (acc, extra) => acc + (extra['price'] as double))
        .toStringAsFixed(2));

    setState(() {
      subtotal =
          double.parse((serviciosTotal + extrasTotal).toStringAsFixed(2));
    });
  }

  void _recalculateTaxesAndTotal() {
    double iva = double.parse((subtotal * 0.16).toStringAsFixed(2));
    double igtf = selectedCurrency == 'Dólares'
        ? double.parse((subtotal * 0.03).toStringAsFixed(2))
        : 0.00;

    setState(() {
      tax = double.parse((iva + igtf).toStringAsFixed(2));
      total = double.parse((subtotal + tax).toStringAsFixed(2));
    });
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
              // Barra superior con título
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
                        'Guardar Presupuesto',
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
              // Contenido del modal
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
                      '¿Deseas guardar este presupuesto?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Esta acción guardará el presupuesto en el sistema',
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
                            _saveBudgetToFirestore();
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

  void _showAddServiceModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: buildAddServiceModal(
            context,
            selectedBienId,
            selectedServiceId,
            bienes,
            tiposServicios,
            _priceController,
            _descriptionController,
            (String? bienId) {
              setState(() {
                selectedBienId = bienId;
              });
            },
            (String? serviceId) {
              setState(() {
                selectedServiceId = serviceId;
              });
            },
            _addService,
          ),
        );
      },
    );
  }
}
