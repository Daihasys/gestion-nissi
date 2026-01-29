import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../paginas/presupuesto/gestion/aprovacion_modal.dart';
import '../../servicios_fb/fb_servicios.dart';
import '../../servicios_fb/fb_presupuesto.dart';
import '../../utils/service_model.dart';
import 'service_servicios_activos.dart';

class ServiciosPage extends StatefulWidget {
  const ServiciosPage({super.key});

  @override
  ServiciosPageState createState() => ServiciosPageState();
}

class ServiciosPageState extends State<ServiciosPage> {
  bool hasPendingApprovals = false;
  final ServicioFB servicioFB = ServicioFB();
  final BudgetService _budgetService = BudgetService(); // Instancia del servicio
  List<Service> services = [];
  String? currency = 'Dólares';
  List<DocumentSnapshot> presupuestos = [];
  bool isLoadingPresupuestos = false;
  String _selectedOrder = 'Fecha';
  bool _isAscending = true;
  int _userLevel = 1;
  String? _currentUserId;
  String? _currentUserName;
  bool _modalShown = false;

  @override
  void initState() {
    super.initState();
    _getUserLevel();
    _checkPendingApprovals();
    _loadPresupuestos();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadPresupuestos();

    // Obtener los argumentos de la ruta
    final arguments =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    // Verificar si debemos mostrar el modal y no se ha mostrado antes
    if (arguments != null &&
        arguments['showAprovacionModal'] == true &&
        !_modalShown &&
        arguments['presupuestosNuevos'] != null) {
      _modalShown = true; // Marcar como mostrado

      WidgetsBinding.instance.addPostFrameCallback((_) {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (BuildContext context) {
            return AprovacionModal(
              presupuestos: arguments['presupuestosNuevos'],
              onUpdateAprovacion: (DocumentReference ref, bool aprovacion, String userId, String userName) {
                _updateAprovacion(ref, aprovacion, userId, userName);
              },
              onShowServiceList: _showServiceListModal,
            );
          },
        );
      });
    }
  }

  Future<void> _checkPendingApprovals() async {
    try {
      var snapshot =
          await FirebaseFirestore.instance.collectionGroup('presupuesto').get();

      var presupuestosPendientes = snapshot.docs.where((doc) {
        var data = doc.data();
        return !data.containsKey('aprovacion') &&
            !data.containsKey('terminado') &&
            !data.containsKey('facturado');
      }).toList();

      if (mounted) {
        setState(() {
          hasPendingApprovals = presupuestosPendientes.isNotEmpty;
        });
      }
    } catch (e) {
      // Eliminar debugPrint
    }
  }

  Future<void> _loadPresupuestos() async {
    try {
      setState(() => isLoadingPresupuestos = true);

      var snapshot =
          await FirebaseFirestore.instance.collectionGroup('presupuesto').get();

      var filteredDocs = snapshot.docs.where((doc) {
        var data = doc.data();

        // Para servicios.dart: mostrar solo los aprobados y pendientes de terminar/facturar
        bool isApproved =
            data.containsKey('aprovacion') && data['aprovacion'] == true;
        bool notTerminated = !data.containsKey('terminado');
        bool notBilled = !data.containsKey('facturado');

        return isApproved && notTerminated && notBilled;
      }).toList();

      if (mounted) {
        setState(() {
          presupuestos = filteredDocs;
          _sortPresupuestos();
          isLoadingPresupuestos = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoadingPresupuestos = false);
      }
    }
  }

  void _sortPresupuestos() {
    presupuestos.sort((a, b) {
      int comparison = 0;
      if (_selectedOrder == 'Fecha') {
        var dateA = a['fechaCreacion'] as Timestamp;
        var dateB = b['fechaCreacion'] as Timestamp;
        comparison = dateA.compareTo(dateB);
      } else if (_selectedOrder == 'Cliente') {
        var clienteA = a.reference.parent.parent;
        var clienteB = b.reference.parent.parent;
        comparison = clienteA?.id.compareTo(clienteB?.id ?? '') ?? 0;
      }
      return _isAscending ? comparison : -comparison;
    });
  }

  Future<void> _updateTerminado(
      DocumentReference presupuestoRef, bool terminado) async {
    if (!terminado && !_canMarkAsCanceled()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Solo usuarios nivel 3 pueden cancelar servicios'),
          backgroundColor: Colors.red,
        ));
      }
      return;
    }

    if (terminado && !_canMarkAsTerminated()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Se requiere nivel 2 o superior para marcar como terminado'),
          backgroundColor: Colors.red,
        ));
      }
      return;
    }

    if (_currentUserId == null || _currentUserName == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Error de autenticación. No se puede actualizar.'),
          backgroundColor: Colors.red,
        ));
      }
      return;
    }

    try {
      final clientId = presupuestoRef.parent.parent!.id;
      await _budgetService.updatePresupuestoStatus(
        presupuestoRef.id,
        clientId,
        {'terminado': terminado},
        currentUserId: _currentUserId!,
        currentUserName: _currentUserName!,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(terminado
              ? 'Servicio marcado como terminado'
              : 'Servicio cancelado'),
          backgroundColor: terminado ? Colors.green : Colors.red,
        ));
      }
      await _loadPresupuestos();
    } catch (e) {
      // Eliminar debugPrint
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Error al actualizar el estado del servicio'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  void _showServiceListModal(
      BuildContext context,
      List<Service> services,
      List<dynamic> extras,
      String? currency,
      String clienteId,
      String bienId,
      DocumentSnapshot presupuesto) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.9,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Encabezado
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Expanded(
                      child: Text(
                        'Detalles del Servicio',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Lista de servicios
              Expanded(
                child: buildNuevoServiceList(
                  services,
                  currency,
                  (_) => null,
                  (bienId) => obtenerDatosDelBien(clienteId, bienId),
                  _userLevel,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<Map<String, dynamic>?> obtenerDatosDelBien(
      String clienteId, String bienId) async {
    return await servicioFB.obtenerLocalidadYDireccion(clienteId, bienId);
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

  bool _canCreatePresupuestos() {
    return _userLevel == 3;
  }

  bool _canManagePresupuestos() {
    return _userLevel >= 2;
  }

  bool _canMarkAsTerminated() {
    return _userLevel >= 2;
  }

  bool _canMarkAsCanceled() {
    return _userLevel == 3;
  }

  void _showAprovacionModal() async {
    try {
      // Obtener presupuestos pendientes
      var snapshot =
          await FirebaseFirestore.instance.collectionGroup('presupuesto').get();

      // Filtrar manualmente los presupuestos nuevos
      var presupuestosPendientes = snapshot.docs.where((doc) {
        var data = doc.data();

        // Verificar que no exista ninguno de los tres campos
        bool noTieneAprovacion = !data.containsKey('aprovacion');
        bool noTieneTerminado = !data.containsKey('terminado');
        bool noTieneFacturado = !data.containsKey('facturado');

        return noTieneAprovacion && noTieneTerminado && noTieneFacturado;
      }).toList();

      if (mounted) {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (BuildContext context) {
            return AprovacionModal(
              presupuestos: presupuestosPendientes,
              onUpdateAprovacion: _updateAprovacion,
              onShowServiceList: _showServiceListModal,
            );
          },
        );
      }
    } catch (e) {
      // Eliminar debugPrint
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar los presupuestos pendientes'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _updateAprovacion(
      DocumentReference presupuestoRef, bool aprovacion, String userId, String userName) async {
    try {
      await _budgetService.updateAprovacion(
        presupuestoRef,
        aprovacion,
        currentUserId: userId,
        currentUserName: userName,
      );
      await _loadPresupuestos();
    } catch (e) {
      // Eliminar debugPrint
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al actualizar la aprobación'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(kToolbarHeight + 20),
        child: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
            onPressed: () => Navigator.pop(context, hasPendingApprovals),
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
                    'Servicios en Ejecución',
                    style: TextStyle(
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
      body: Stack(
        children: [
          Column(
            children: [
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildSortButton('Fecha', Icons.calendar_today),
                  _buildSortButton('Cliente', Icons.person),
                ],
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
                                  Icons.engineering,
                                  size: 30,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Cargando servicios...',
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: presupuestos.length,
                        itemBuilder: (context, index) {
                          var presupuesto = presupuestos[index];
                          var fechaCreacion =
                              presupuesto['fechaCreacion'] as Timestamp;
                          var formattedDate = DateFormat('dd/MM/yyyy hh:mm a')
                              .format(fechaCreacion.toDate());

                          var clienteRef = presupuesto.reference.parent.parent;
                          return FutureBuilder<DocumentSnapshot>(
                            future: clienteRef?.get(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return ListTile(
                                  title: Text('Cargando cliente...'),
                                  enabled: false,
                                );
                              }
                              if (snapshot.hasError) {
                                debugPrint(
                                    "Error al obtener cliente: ${snapshot.error}");
                                return Text('Error al cargar cliente');
                              }
                              if (!snapshot.hasData || snapshot.data == null) {
                                return Text('Cliente no encontrado');
                              }
                              var clienteData = snapshot.data!;
                              var clienteInfo =
                                  clienteData.data() as Map<String, dynamic>;
                              var nombreCliente =
                                  clienteInfo['name'] ?? 'Desconocido';
                              var cedulaCliente =
                                  clienteInfo['id'] ?? 'Desconocido';

                              var servicios = (presupuesto['servicios'] as List)
                                  .map((serviceData) {
                                var data = serviceData as Map<String, dynamic>;
                                return Service.fromMap(data);
                              }).toList();

                              var extras = (presupuesto['extras'] as List?)
                                      ?.map((extraData) {
                                    var data =
                                        extraData as Map<String, dynamic>;
                                    return Service(
                                      id: '',
                                      uniqueId: '',
                                      name: data['name'] ?? 'Extra sin nombre',
                                      serial: '',
                                      serviceName: 'Extra',
                                      price: (data['price'] ?? 0.0).toDouble(),
                                      description: '',
                                    );
                                  }).toList() ??
                                  [];

                              // ignore: unused_local_variable
                              var todosLosServicios = [...servicios, ...extras];

                              return Card(
                                elevation: 4,
                                margin: const EdgeInsets.symmetric(
                                    vertical: 6, horizontal: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: IntrinsicHeight(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.all(16.0),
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
                                                    fontSize: 14),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                'Documento: $cedulaCliente',
                                                style: const TextStyle(
                                                    fontSize: 14),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      _buildActionButtons(presupuesto),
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
          if (_canCreatePresupuestos() || _canManagePresupuestos())
            Positioned(
              bottom: 16,
              right: 16,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_canManagePresupuestos())
                    FloatingActionButton(
                      heroTag: 'guardarPDF',
                      onPressed: () => _showAprovacionModal(),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.edit_note, color: Colors.white),
                          Text(
                            'Aprobar',
                            style: TextStyle(fontSize: 10, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (_canCreatePresupuestos())
                    FloatingActionButton(
                      heroTag: 'agregarServicio',
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      onPressed: () async {
                        final result = await Navigator.pushNamed(
                            context, '/addPresupuesto');
                        if (result == true) {
                          _checkPendingApprovals();
                        }
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.add, color: Colors.white),
                          Text(
                            'Nuevo',
                            style: TextStyle(fontSize: 10, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSortButton(String label, IconData icon) {
    bool isSelected = _selectedOrder == label;
    return TextButton.icon(
      onPressed: () {
        setState(() {
          if (_selectedOrder == label) {
            _isAscending = !_isAscending;
          } else {
            _selectedOrder = label;
            _isAscending = true;
          }
          _sortPresupuestos();
        });
      },
      icon: Icon(
        icon,
        color: isSelected ? Theme.of(context).colorScheme.secondary : null,
      ),
      label: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color:
                  isSelected ? Theme.of(context).colorScheme.secondary : null,
            ),
          ),
          if (isSelected)
            Icon(
              _isAscending ? Icons.arrow_upward : Icons.arrow_downward,
              size: 16,
            ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(DocumentSnapshot presupuesto) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildActionButton(
            onPressed: () {
              var servicios =
                  (presupuesto['servicios'] as List).map((serviceData) {
                var data = serviceData as Map<String, dynamic>;
                return Service.fromMap(data);
              }).toList();

              var extras = (presupuesto['extras'] as List?)?.map((extraData) {
                    var data = extraData as Map<String, dynamic>;
                    return Service(
                      id: '',
                      uniqueId: '',
                      name: data['name'] ?? 'Extra sin nombre',
                      serial: '',
                      serviceName: 'Extra',
                      price: (data['price'] ?? 0.0).toDouble(),
                      description: '',
                    );
                  }).toList() ??
                  [];

              _showServiceListModal(
                context,
                [...servicios, ...extras],
                extras,
                currency,
                presupuesto.reference.parent.parent?.id ?? '',
                presupuesto.reference.parent.parent?.id ?? '',
                presupuesto,
              );
            },
            icon: Icons.remove_red_eye,
            label: 'Ver',
            color: Theme.of(context).colorScheme.primary,
          ),
          if (_canMarkAsTerminated())
            _buildActionButton(
              onPressed: () => _updateTerminado(presupuesto.reference, true),
              icon: Icons.check_circle,
              label: 'Terminar',
              color: Colors.green,
            ),
          if (_canMarkAsCanceled())
            _buildActionButton(
              onPressed: () => _updateTerminado(presupuesto.reference, false),
              icon: Icons.cancel,
              label: 'Cancelar',
              color: Colors.red,
            ),
        ],
      ),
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
