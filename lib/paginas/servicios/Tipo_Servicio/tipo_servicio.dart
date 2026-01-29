import 'package:flutter/material.dart';
import '../../../servicios_fb/fb_servicios.dart';
import 'edit_tipo_servicio.dart';
import 'add_tipo_servicio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../utils/tipos_servicio_pdf_generator.dart';

class ManageServiceTypesPage extends StatefulWidget {
  const ManageServiceTypesPage({super.key});

  @override
  ManageServiceTypesPageState createState() => ManageServiceTypesPageState();
}

class ManageServiceTypesPageState extends State<ManageServiceTypesPage> {
  final ServicioFB servicioFB = ServicioFB();
  List<dynamic> tiposServicio = [];
  List<dynamic> tiposServicioFiltrados = [];
  final TextEditingController _searchController = TextEditingController();
  late BuildContext _context;
  int _userLevel = 1; // Nivel por defecto
  String? _currentUserId;
  String? _currentUserName;

  @override
  void initState() {
    super.initState();
    _getUserLevel();
    loadTiposServicio();
    _searchController.addListener(_filtrarTiposServicio);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filtrarTiposServicio() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        tiposServicioFiltrados = List.from(tiposServicio);
      } else {
        tiposServicioFiltrados = tiposServicio
            .where((tipo) =>
                tipo['nombre'].toString().toLowerCase().contains(query))
            .toList();
        _ordenarLista(tiposServicioFiltrados);
      }
    });
  }

  Future<void> loadTiposServicio() async {
    final data = await servicioFB.mostrarTiposServicio();
    if (mounted) {
      setState(() {
        tiposServicio = data;
        _ordenarLista(tiposServicio);
        tiposServicioFiltrados = List.from(tiposServicio);
      });
    }
  }

  void _ordenarLista(List<dynamic> lista) {
    lista.sort((a, b) => a['nombre']
        .toString()
        .toLowerCase()
        .compareTo(b['nombre'].toString().toLowerCase()));
  }

  void _agregarTipoServicio(Map<String, dynamic> nuevoTipoServicio) {
    setState(() {
      tiposServicio.add(nuevoTipoServicio);
      _ordenarLista(tiposServicio);
      _filtrarTiposServicio();
    });
  }

  void _mostrarSnackBar(String mensaje, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(_context).showSnackBar(
        SnackBar(
          content: Text(mensaje),
          backgroundColor: color,
        ),
      );
    }
  }

  // Agregar método para obtener el nivel del usuario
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

  // Métodos de control de permisos
  bool _canEdit(Map<String, dynamic> tipoServicio) {
    if (_userLevel == 3) return true;
    if (_userLevel == 2) {
      final createdAt = tipoServicio['createdAt'] != null
          ? (tipoServicio['createdAt'] as Timestamp).toDate()
          : DateTime.now();
      final now = DateTime.now();
      final difference = now.difference(createdAt);
      return difference.inHours < 2;
    }
    return false;
  }

  bool _canDelete() {
    return _userLevel == 3;
  }

  bool _canAdd() {
    return _userLevel >= 2;
  }

  void _imprimirListaTiposServicio({required String tipo}) async {
    try {
      await TiposServicioPdfGenerator.generateAndSharePDF(
        context: context,
        tiposServicio: tiposServicioFiltrados,
        titulo: 'Lista de Tipos de Servicio',
        tipo: tipo,
      );
    } catch (e) {
      debugPrint('Error al procesar el PDF: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al generar el PDF: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    _context = context;
    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, true);
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/logo_blanco.png',
                fit: BoxFit.contain,
                width: 60,
              ),
              const SizedBox(width: 8),
              const Text(
                'Tipos de Servicio',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 24.0,
                ),
              ),
            ],
          ),
          centerTitle: true,
          backgroundColor: Theme.of(context).colorScheme.primary,
          automaticallyImplyLeading: false,
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextField(
                controller: _searchController,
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
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear,
                              color: Theme.of(context).colorScheme.primary),
                          onPressed: () {
                            _searchController.clear();
                            _filtrarTiposServicio();
                          },
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: tiposServicioFiltrados.isEmpty &&
                      _searchController.text.isEmpty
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
                                Icons.build,
                                size: 30,
                                color: Theme.of(context).primaryColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Cargando tipos de servicio...',
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : tiposServicioFiltrados.isEmpty
                      ? const Center(
                          child: Text('No se encontraron resultados'))
                      : ListView.builder(
                          itemCount: tiposServicioFiltrados.length,
                          itemBuilder: (context, index) {
                            return Card(
                              elevation: 4,
                              margin: const EdgeInsets.symmetric(
                                  vertical: 6, horizontal: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                title: Text(
                                  tiposServicioFiltrados[index]['nombre'],
                                  style: const TextStyle(
                                    fontSize: 16.0,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_canEdit(tiposServicioFiltrados[index]))
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        onPressed: () {
                                          showDialog(
                                            context: context,
                                            builder:
                                                (BuildContext dialogContext) {
                                              return EditTipoServicio(
                                                tipoServicio:
                                                    tiposServicioFiltrados[
                                                        index],
                                                onSave:
                                                    (tipoServicioActualizado) async {
                                                  if (_currentUserId == null || _currentUserName == null) {
                                                    _mostrarSnackBar(
                                                      'Error de autenticación al actualizar.',
                                                      Colors.red,
                                                    );
                                                    return;
                                                  }
                                                  await servicioFB
                                                      .updateTipoServicio(
                                                          tipoServicioActualizado,
                                                          currentUserId: _currentUserId!,
                                                          currentUserName: _currentUserName!,
                                                      );
                                                  if (mounted) {
                                                    setState(() {
                                                      final originalIndex =
                                                          tiposServicio.indexWhere(
                                                              (tipo) =>
                                                                  tipo['uid'] ==
                                                                  tipoServicioActualizado[
                                                                      'uid']);
                                                      if (originalIndex != -1) {
                                                        tiposServicio[
                                                                originalIndex] =
                                                            tipoServicioActualizado;
                                                        _filtrarTiposServicio();
                                                      }
                                                    });
                                                    _mostrarSnackBar(
                                                      "Tipo de servicio actualizado exitosamente",
                                                      Colors.green,
                                                    );
                                                  }
                                                },
                                              );
                                            },
                                          );
                                        },
                                      ),
                                    if (_canDelete())
                                      IconButton(
                                        icon: const Icon(Icons.delete),
                                        color:
                                            Theme.of(context).colorScheme.error,
                                        onPressed: () async {
                                          final String nombre =
                                              tiposServicioFiltrados[index]
                                                  ['nombre'];
                                          final String uid =
                                              tiposServicioFiltrados[index]
                                                  ['uid'];

                                          final bool? confirmDelete =
                                              await _showDeleteConfirmationDialog(
                                            context,
                                            nombre,
                                          );

                                          if (confirmDelete == true) {
                                            if (_currentUserId == null || _currentUserName == null) {
                                              _mostrarSnackBar(
                                                'Error de autenticación al eliminar.',
                                                Colors.red,
                                              );
                                              return;
                                            }
                                            try {
                                              await servicioFB
                                                  .borrarTipoServicio(
                                                      uid,
                                                      currentUserId: _currentUserId!,
                                                      currentUserName: _currentUserName!,
                                                  );
                                              if (mounted) {
                                                setState(() {
                                                  tiposServicio.removeWhere(
                                                      (tipo) =>
                                                          tipo['uid'] == uid);
                                                  _filtrarTiposServicio();
                                                });
                                                _mostrarSnackBar(
                                                  "$nombre eliminado correctamente",
                                                  Colors.green,
                                                );
                                              }
                                            } catch (e) {
                                              if (mounted) {
                                                _mostrarSnackBar(
                                                  "Error al eliminar el tipo de servicio",
                                                  Colors.red,
                                                );
                                              }
                                            }
                                          }
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
        floatingActionButton: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (_canAdd())
              FloatingActionButton(
                heroTag: 'guardarPDF',
                onPressed: () => _imprimirListaTiposServicio(tipo: 'guardar'),
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.picture_as_pdf, color: Colors.white),
                    Text(
                      'PDF',
                      style: TextStyle(fontSize: 10, color: Colors.white),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            if (_canAdd())
              FloatingActionButton(
                heroTag: 'agregarTipoServicio',
                backgroundColor: Theme.of(context).colorScheme.primary,
                onPressed: () {
                  _showAddTipoServicioModal(context);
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
    );
  }

  void _showAddTipoServicioModal(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          child: Container(
            constraints: const BoxConstraints(
              maxWidth: 400, // Ancho máximo
              maxHeight: 300, // Alto máximo
            ),
            child: AddTipoServicio(
              isModal: true,
              onAdd: (nombre) async {
                if (_currentUserId == null || _currentUserName == null) {
                  _mostrarSnackBar(
                    'Error de autenticación al agregar.',
                    Colors.red,
                  );
                  return;
                }
                await servicioFB.agregarTipoServicio(
                  {'nombre': nombre},
                  currentUserId: _currentUserId!,
                  currentUserName: _currentUserName!,
                );
                if (mounted) {
                  loadTiposServicio();
                  _mostrarSnackBar(
                    "$nombre agregado exitosamente",
                    Colors.green,
                  );
                }
              },
            ),
          ),
        );
      },
    );
  }

  Future<bool?> _showDeleteConfirmationDialog(
      BuildContext context, String tipoServicioNombre) async {
    bool isLoading = false;

    return showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.8,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.error,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(15),
                            topRight: Radius.circular(15),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back,
                                  color: Colors.white),
                              onPressed: () => Navigator.of(context).pop(false),
                            ),
                            Flexible(
                              child: Text(
                                'Eliminar Tipo de Servicio',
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
                              Icons.warning_rounded,
                              color: Theme.of(context).colorScheme.error,
                              size: 48,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '¿Estás seguro de que deseas eliminar el tipo de servicio $tipoServicioNombre?',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Esta acción no se puede deshacer',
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
                                  heroTag: 'cancelarBorrado',
                                  backgroundColor: Colors.grey,
                                  onPressed: () =>
                                      Navigator.of(context).pop(false),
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
                                  heroTag: 'confirmarBorrado',
                                  backgroundColor:
                                      Theme.of(context).colorScheme.error,
                                  onPressed: isLoading
                                      ? null
                                      : () {
                                          setState(() => isLoading = true);
                                          Navigator.of(context).pop(true);
                                        },
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      isLoading
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(Icons.delete,
                                              color: Colors.white),
                                      const Text(
                                        'Eliminar',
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
                ),
              ),
            );
          },
        );
      },
    );
  }
}
