import '../../servicios_fb/fb_bienes.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../utils/bienes_pdf_generator.dart';
import 'modal_bienes.dart';
import '../servicios/historial_informes_page.dart';
import 'mantenimiento_control.dart';

class Bienes extends StatefulWidget {
  const Bienes({super.key});

  @override
  State<Bienes> createState() => _BienesState();
}

class _BienesState extends State<Bienes> {
  // Estado del usuario actual
  int _userLevel = 1;
  String? _currentUserId;
  String? _currentUserName;

  // Estado de la pantalla
  String clientId = '';
  List<Map<String, dynamic>> bienes = [];
  List<Map<String, dynamic>> filteredBienes = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadBienes();
    _searchController.addListener(() {
      _filterBienes(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
          _userLevel = userDoc.data()?['nivel'] ?? 1;
          _currentUserId = user.uid;
          _currentUserName = userDoc.data()?['nombre'] ?? 'Usuario desconocido';
        });
      }
    }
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

  bool _canEdit(Map<String, dynamic> bien) {
    if (_userLevel == 3) return true;
    if (_userLevel == 2) {
      // Verificar si el bien fue creado hace menos de 2 horas
      final createdAt = bien['createdAt'] != null
          ? (bien['createdAt'] as Timestamp).toDate()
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    clientId = args['clientId'] ?? '';
    _loadBienes();
  }

  Future<void> _loadBienes() async {
    bienes = await mostrarBienesConLocalidad(
        clientId); // Asegúrate de usar mostrarBienesConLocalidad
    setState(() {
      filteredBienes = bienes;
    });
  }

  void _filterBienes(String query) {
    final filtered = bienes.where((bien) {
      final tipoBienNombre = bien['tipoBienNombre'].toLowerCase();
      final descripcion = bien['descripcion'].toLowerCase();
      final serial = bien['serial'].toLowerCase();
      final localidad = bien['localidadName'].toLowerCase();
      final searchLower = query.toLowerCase();

      return tipoBienNombre.contains(searchLower) ||
          descripcion.contains(searchLower) ||
          serial.contains(searchLower) ||
          localidad.contains(searchLower);
    }).toList();

    setState(() {
      filteredBienes = filtered;
    });
  }

  Future<bool?> _showDeleteConfirmationDialog(
      BuildContext context, String tipoBienNombre) async {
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
                                'Eliminar Bien',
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
                              '¿Estás seguro de que deseas eliminar el bien $tipoBienNombre?',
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

  void _showBienDetails(Map<String, dynamic> bien) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Título
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      bien['tipoBienNombre'] ?? 'Tipo de bien no disponible',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            // Contenido
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildInfoRow(Icons.numbers, 'Serial',
                      bien['serial'] ?? 'No disponible'),
                  const SizedBox(height: 16),
                  _buildInfoRow(Icons.description, 'Descripción',
                      bien['descripcion'] ?? 'No disponible'),
                  const SizedBox(height: 16),
                  _buildInfoRow(
                      Icons.info, 'Estado', bien['estado'] ?? 'No disponible'),
                  const SizedBox(height: 16),
                  _buildInfoRow(Icons.location_city, 'Localidad',
                      bien['localidadName'] ?? 'No disponible'),
                  const SizedBox(height: 16),
                  _buildInfoRow(Icons.location_on, 'Dirección',
                      bien['direccion'] ?? 'No disponible'),
                  if (bien['imagenUrl'] != null &&
                      bien['imagenUrl'].isNotEmpty) ...[
                    const SizedBox(height: 24),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        bien['imagenUrl'],
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Center(
                        child: SizedBox(
                          width: 80,
                          child: Material(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              onTap: () {
                                Navigator.pop(context);
                                debugPrint(
                                    'Navegando a historial desde bienes con bienId: ${bien['uid']} y clienteId: $clientId');
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => HistorialInformesPage(
                                      bienId: bien['uid'],
                                      clienteId: clientId,
                                    ),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(
                                      Icons.history,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Historial',
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_canEdit(bien)) ...[
                        const SizedBox(width: 16),
                        MantenimientoControl(
                          bien: bien,
                          clientId: clientId,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditBienModal(Map<String, dynamic> bien) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          contentPadding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          content: SizedBox(
            width: MediaQuery.of(context).size.width * 0.85,
            height: MediaQuery.of(context).size.height * 0.8,
            child: ModalBienes(
              bienData: {
                ...bien,
                'clientId': clientId,
              },
              clientId: clientId,
            ),
          ),
        );
      },
    ).then((result) {
      if (result == true) {
        setState(() {
          _loadBienes();
        });
      }
    });
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.blue[700]),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(value),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddBienModal(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          contentPadding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          content: SizedBox(
            width: MediaQuery.of(context).size.width * 0.85,
            height: MediaQuery.of(context).size.height * 0.8,
            child: ModalBienes(
              clientId: clientId,
            ),
          ),
        );
      },
    ).then((result) {
      if (result == true) {
        setState(() {
          _loadBienes();
        });
      }
    });
  }

  Future<void> _deleteBien(Map<String, dynamic> bien) async {
    final bool? confirmed =
        await _showDeleteConfirmationDialog(context, bien['tipoBienNombre']);

    if (confirmed == true) {
      if (_currentUserId == null || _currentUserName == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Error de autenticación. No se puede borrar.'),
          backgroundColor: Colors.red,
        ));
        return;
      }
      try {
        await borrarBien(
          clientId,
          bien['uid'],
          currentUserId: _currentUserId!,
          currentUserName: _currentUserName!,
        );
        _loadBienes(); // Recargar la lista
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al borrar el bien: $e')),
          );
        }
      }
    }
  }

  void _imprimirListaBienes({required String tipo}) async {
    try {
      await BienesPdfGenerator.generateAndSharePDF(
        context: context,
        bienes: filteredBienes,
        titulo: 'Lista de Bienes',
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
    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, bienes.isNotEmpty);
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
                'Bienes',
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
                            _filterBienes('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder(
                future: mostrarBienesConLocalidad(clientId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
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
                                Icons.home_work,
                                size: 30,
                                color: Theme.of(context).primaryColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Cargando bienes...',
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  } else if (snapshot.hasError) {
                    return Center(child: Text("Error: ${snapshot.error}"));
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(
                        child: Text("No hay Bienes disponibles."));
                  }
                  return ListView.builder(
                    itemCount: filteredBienes.length,
                    itemBuilder: (context, index) {
                      final bien = filteredBienes[index];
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
                            bien['tipoBienNombre'] ??
                                'Tipo de bien no disponible',
                            style: const TextStyle(
                              fontSize: 16.0,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                'Serial: ${bien['serial'] ?? 'No disponible'}',
                                style: TextStyle(
                                    fontSize: 14.0, color: Colors.grey[600]),
                              ),
                              Text(
                                'Localidad: ${bien['localidadName'] ?? 'No disponible'}',
                                style: TextStyle(
                                    fontSize: 14.0, color: Colors.grey[600]),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_canEdit(bien))
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  color: Theme.of(context).colorScheme.primary,
                                  onPressed: () => _showEditBienModal(bien),
                                ),
                              if (_canDelete())
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  color: Theme.of(context).colorScheme.error,
                                  onPressed: () => _deleteBien(bien),
                                ),
                            ],
                          ),
                          onTap: () => _showBienDetails(bien),
                        ),
                      );
                    },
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
                onPressed: () => _imprimirListaBienes(tipo: 'guardar'),
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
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
                heroTag: 'agregarBien',
                backgroundColor: Theme.of(context).colorScheme.primary,
                onPressed: () => _showAddBienModal(context),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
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
}
