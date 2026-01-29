import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../utils/service_model.dart';
import '../../../utils/presupuesto_pdf_generator.dart';
import '../../../utils/presupuesto_thermal_printer.dart';
import 'gestion_presupuesto_modal.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../servicios_fb/fb_presupuesto.dart';

class AprovacionModal extends StatefulWidget {
  final List<DocumentSnapshot> presupuestos;
  final Function(DocumentReference, bool, String, String) onUpdateAprovacion;
  final Function(BuildContext, List<Service>, List<dynamic>, String?, String,
      String, DocumentSnapshot) onShowServiceList;

  const AprovacionModal({
    super.key,
    required this.presupuestos,
    required this.onUpdateAprovacion,
    required this.onShowServiceList,
  });

  @override
  State<AprovacionModal> createState() => _AprovacionModalState();
}

class _AprovacionModalState extends State<AprovacionModal> {
  late List<DocumentSnapshot> _presupuestosList;
  int _userLevel = 1;
  String? _currentUserId;
  String? _currentUserName;

  @override
  void initState() {
    super.initState();
    _presupuestosList = List.from(widget.presupuestos);
    _getUserLevel();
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
          _currentUserId = user.uid;
          _currentUserName = userDoc.data()?['nombre'] ?? 'Usuario desconocido';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: _buildPresupuestosList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const Expanded(
            child: Text(
              'Presupuestos por Aprobar',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresupuestosList() {
    if (_presupuestosList.isEmpty) {
      return const Center(
        child: Text(
          'No hay presupuestos pendientes por aprobar',
          style: TextStyle(fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      itemCount: _presupuestosList.length,
      itemBuilder: (context, index) {
        var presupuesto = _presupuestosList[index];
        return _buildPresupuestoCard(presupuesto);
      },
    );
  }

  Widget _buildPresupuestoCard(DocumentSnapshot presupuesto) {
    var fechaCreacion = presupuesto['fechaCreacion'] as Timestamp;
    var formattedDate =
        DateFormat('dd/MM/yyyy hh:mm a').format(fechaCreacion.toDate());
    var clienteRef = presupuesto.reference.parent.parent;

    return FutureBuilder<DocumentSnapshot>(
      future: clienteRef?.get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingCard();
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return _buildErrorCard();
        }

        return _buildCompleteCard(
          presupuesto,
          snapshot.data!,
          formattedDate,
        );
      },
    );
  }

  Widget _buildLoadingCard() {
    return const Card(
      margin: EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      child: ListTile(
        title: Text('Cargando...'),
      ),
    );
  }

  Widget _buildErrorCard() {
    return const Card(
      margin: EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      child: ListTile(
        title: Text('Error al cargar cliente'),
      ),
    );
  }

  Widget _buildCompleteCard(
    DocumentSnapshot presupuesto,
    DocumentSnapshot clienteData,
    String formattedDate,
  ) {
    var clienteInfo = clienteData.data() as Map<String, dynamic>;
    var nombreCliente = clienteInfo['name'] ?? 'Desconocido';
    var cedulaCliente = clienteInfo['id'] ?? 'Desconocido';
    var servicios = _getServicios(presupuesto);

    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _buildCardContent(
                formattedDate,
                nombreCliente,
                cedulaCliente,
              ),
            ),
            _buildCardActions(
              presupuesto,
              servicios,
              nombreCliente,
              cedulaCliente,
            ),
          ],
        ),
      ),
    );
  }

  List<Service> _getServicios(DocumentSnapshot presupuesto) {
    return (presupuesto['servicios'] as List).map((serviceData) {
      var data = serviceData as Map<String, dynamic>;
      return Service.fromMap(data);
    }).toList();
  }

  Widget _buildCardContent(
    String formattedDate,
    String nombreCliente,
    String cedulaCliente,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            'Documento: $cedulaCliente',
            style: const TextStyle(fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildCardActions(
    DocumentSnapshot presupuesto,
    List<Service> servicios,
    String nombreCliente,
    String cedulaCliente,
  ) {
    if (_userLevel != 3) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildActionButton(
            onPressed: () => _handlePreview(
                presupuesto, servicios, nombreCliente, cedulaCliente),
            icon: Icons.remove_red_eye,
            label: 'Ver',
            color: Theme.of(context).colorScheme.primary,
          ),
          _buildActionButton(
            onPressed: () {
              _handlePdfGeneration(
                presupuesto,
                servicios,
                nombreCliente,
                cedulaCliente,
              );
            },
            icon: Icons.picture_as_pdf,
            label: 'PDF',
            color: Colors.red,
          ),
          _buildActionButton(
            onPressed: () => _showGestionDialog(presupuesto),
            icon: Icons.settings,
            label: 'Gestión',
            color: Colors.orange,
          ),
        ],
      ),
    );
  }

  void _handlePreview(
    DocumentSnapshot presupuesto,
    List<Service> servicios,
    String nombreCliente,
    String cedulaCliente,
  ) {
    final simboloMoneda = presupuesto['moneda'] == 'Bolívares' ? 'Bs.' : '\$';

    ThermalPrinterManager.showPreview(
      context: context,
      presupuesto: presupuesto,
      services: servicios,
      nombreCliente: nombreCliente,
      cedulaCliente: cedulaCliente,
      simboloMoneda: simboloMoneda,
    );
  }

  Future<void> _handlePdfGeneration(
    DocumentSnapshot presupuesto,
    List<Service> servicios,
    String nombreCliente,
    String cedulaCliente,
  ) async {
    try {
      debugPrint('=== Iniciando generación de PDF ===');
      final data = presupuesto.data() as Map<String, dynamic>;

      // Verificar que el documento tenga todos los campos necesarios
      debugPrint('Verificando campos del documento:');
      debugPrint('Subtotal: ${data['subtotal']}');
      debugPrint('IVA: ${data['iva']}');
      debugPrint('IGTF: ${data['igtf']}');
      debugPrint('Total: ${data['total']}');
      debugPrint('Extras: ${data['extras']}');
      debugPrint('Fecha Creación: ${data['fechaCreacion']}');
      debugPrint(
          'Estado: ${data['aprovacion'] == true ? 'Aprobado' : 'Rechazado'}');

      final simboloMoneda = data['moneda'] == 'Dólares' ? '\$' : 'Bs';

      // Asegurarnos de que los servicios estén en el formato correcto
      final List<Service> serviciosFormateados = servicios.map((servicio) {
        debugPrint('Procesando servicio: ${servicio.toJson()}');
        return Service(
          id: servicio.id,
          uniqueId: servicio.uniqueId,
          name: servicio.name,
          serial: servicio.serial,
          serviceName: servicio.serviceName,
          price: servicio.price,
          currency: servicio.currency,
          description: servicio.description,
          localidad: servicio.localidad,
          bienId: servicio.bienId,
        );
      }).toList();

      await PresupuestoPdfGenerator.generateAndSharePDF(
        context: context,
        presupuesto: presupuesto,
        services: serviciosFormateados,
        nombreCliente: nombreCliente,
        cedulaCliente: cedulaCliente,
        simboloMoneda: simboloMoneda,
      );

      // Registrar auditoría
      if (_currentUserId != null && _currentUserName != null) {
        final budgetService = BudgetService(); // Necesitamos una instancia para el servicio de auditoría
        await budgetService.addAuditLog(
          userId: _currentUserId!,
          userName: _currentUserName!,
          action: 'IMPRIMIR_PDF',
          module: 'PRESUPUESTOS',
          details: {
            'presupuestoId': presupuesto.id,
            'clienteId': presupuesto.reference.parent.parent?.id,
          },
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF generado exitosamente'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('Error al generar PDF: $e');
      debugPrint('Stack trace: $stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al generar PDF: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleUpdateAprovacion(
      DocumentReference ref, bool aprovacion) async {
    if (_userLevel != 3) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No tienes permisos para actualizar presupuestos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_currentUserId == null || _currentUserName == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error de autenticación. No se puede actualizar.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      await widget.onUpdateAprovacion(
          ref, aprovacion, _currentUserId!, _currentUserName!);

      setState(() {
        _presupuestosList.removeWhere((doc) => doc.reference == ref);
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              aprovacion ? 'Presupuesto aprobado' : 'Presupuesto rechazado'),
          backgroundColor: aprovacion ? Colors.green : Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al actualizar el presupuesto: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showGestionDialog(DocumentSnapshot presupuesto) {
    if (_userLevel != 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No tienes permisos para gestionar presupuestos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return GestionPresupuestoModal(
          presupuesto: presupuesto,
          onUpdateAprovacion: (ref, aprovacion) =>
              _handleUpdateAprovacion(ref, aprovacion),
        );
      },
    );
  }

  Widget _buildActionButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return SizedBox(
      width: 40,
      height: 40,
      child: FloatingActionButton(
        heroTag: null,
        onPressed: onPressed,
        backgroundColor: color,
        mini: true,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 16),
            Text(
              label,
              style: const TextStyle(fontSize: 8, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
