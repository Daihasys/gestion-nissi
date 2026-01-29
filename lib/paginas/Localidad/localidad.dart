import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'edit_localidad.dart';
import '../../servicios_fb/fb_localidades.dart';
import 'add_localidades.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../utils/localidades_pdf_generator.dart';

class Localidades extends StatefulWidget {
  const Localidades({super.key});

  @override
  State<Localidades> createState() => _LocalidadesState();
}

class _LocalidadesState extends State<Localidades> {
  List<dynamic> localidades = [];
  List<dynamic> localidadesFiltradas = [];
  final TextEditingController _searchController = TextEditingController();
  final RouteService routeService = RouteService();
  int _userLevel = 1; // Nivel por defecto
  String? _currentUserId;
  String? _currentUserName;

  @override
  void initState() {
    super.initState();
    _getUserLevel();
    loadLocalidades();
    _searchController.addListener(_filtrarLocalidades);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filtrarLocalidades() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        localidadesFiltradas = List.from(localidades);
      } else {
        localidadesFiltradas = localidades
            .where((localidad) =>
                localidad['ciudad'].toString().toLowerCase().contains(query) ||
                localidad['estado'].toString().toLowerCase().contains(query))
            .toList();
        _ordenarLista(localidadesFiltradas);
      }
    });
  }

  void _ordenarLista(List<dynamic> lista) {
    lista.sort((a, b) => a['ciudad']
        .toString()
        .toLowerCase()
        .compareTo(b['ciudad'].toString().toLowerCase()));
  }

  Future<void> loadLocalidades() async {
    final data = await mostrarLocalidades();
    if (mounted) {
      setState(() {
        localidades = data;
        _ordenarLista(localidades);
        localidadesFiltradas = List.from(localidades);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              'Localidades',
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
                          _filtrarLocalidades();
                        },
                      )
                    : null,
              ),
            ),
          ),
          // Lista de localidades
          Expanded(
            child: localidadesFiltradas.isEmpty &&
                    _searchController.text.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : localidadesFiltradas.isEmpty
                    ? const Center(
                        child: Text('No se encontraron resultados'),
                      )
                    : ListView.builder(
                        itemCount: localidadesFiltradas.length,
                        itemBuilder: (context, index) {
                          final localidad = localidadesFiltradas[index];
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
                                localidad['ciudad'],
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
                                    'Estado: ${localidad['estado']}',
                                    style: TextStyle(
                                      fontSize: 14.0,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_canEdit(localidad))
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      onPressed: () {
                                        showDialog(
                                          context: context,
                                          builder: (context) {
                                            return AlertDialog(
                                              contentPadding: EdgeInsets.zero,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(15),
                                              ),
                                              content: SizedBox(
                                                width: MediaQuery.of(context)
                                                        .size
                                                        .width *
                                                    0.85,
                                                height: MediaQuery.of(context)
                                                        .size
                                                        .height *
                                                    0.8,
                                                child: EditLocalidad(
                                                  localidad: localidad,
                                                  onSave:
                                                      (updatedLocalidad) async {
                                                    if (_currentUserId == null || _currentUserName == null) {
                                                      ScaffoldMessenger.of(context).showSnackBar(
                                                        const SnackBar(
                                                          content: Text('Error de autenticación al actualizar.'),
                                                          backgroundColor: Colors.red,
                                                        ),
                                                      );
                                                      return;
                                                    }
                                                    await routeService
                                                        .updateLocalidad(
                                                            updatedLocalidad,
                                                            currentUserId: _currentUserId!,
                                                            currentUserName: _currentUserName!,
                                                          );
                                                    setState(() {
                                                      final originalIndex =
                                                          localidades.indexWhere(
                                                              (loc) =>
                                                                  loc['uid'] ==
                                                                  updatedLocalidad[
                                                                      'uid']);
                                                      if (originalIndex != -1) {
                                                        localidades[
                                                                originalIndex] =
                                                            updatedLocalidad;
                                                        _filtrarLocalidades();
                                                      }
                                                    });
                                                  },
                                                ),
                                              ),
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
                                        final String ciudad =
                                            localidad['ciudad'];
                                        final String uid = localidad['uid'];

                                        final bool? confirmDelete =
                                            await _showDeleteConfirmationDialog(
                                          context,
                                          ciudad,
                                        );

                                        if (confirmDelete == true) {
                                          if (_currentUserId == null || _currentUserName == null) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(
                                                content: Text('Error de autenticación al eliminar.'),
                                                backgroundColor: Colors.red,
                                              ),
                                            );
                                            return;
                                          }
                                          try {
                                            await routeService.borrarLocalidad(
                                              uid,
                                              currentUserId: _currentUserId!,
                                              currentUserName: _currentUserName!,
                                            );
                                            if (mounted) {
                                              setState(() {
                                                localidades.removeWhere(
                                                    (loc) => loc['uid'] == uid);
                                                _filtrarLocalidades();
                                              });
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                      "$ciudad eliminada correctamente"),
                                                  backgroundColor: Colors.green,
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                      "Error al eliminar la localidad"),
                                                  backgroundColor: Colors.red,
                                                ),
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
      floatingActionButton: _canAdd()
          ? Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FloatingActionButton(
                  heroTag: 'guardarPDF',
                  onPressed: () => _imprimirListaLocalidades(tipo: 'guardar'),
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
                FloatingActionButton(
                  heroTag: 'agregarLocalidad',
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        return AlertDialog(
                          contentPadding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          content: SizedBox(
                            width: MediaQuery.of(context).size.width * 0.85,
                            height: MediaQuery.of(context).size.height * 0.8,
                            child: AddLocalidadDialog(
                              onSave: () {
                                setState(() {
                                  loadLocalidades();
                                });
                              },
                            ),
                          ),
                        );
                      },
                    );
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
            )
          : null,
    );
  }

  Future<List> mostrarLocalidades() async {
    List localidades = [];
    QuerySnapshot queryLocalidades =
        await FirebaseFirestore.instance.collection("localidad").get();
    for (var doc in queryLocalidades.docs) {
      final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      final localidad = {
        "ciudad": data['nombre'],
        "estado": data['estado'],
        "uid": doc.id,
        "createdAt": data['createdAt'] ?? Timestamp.now(),
      };
      localidades.add(localidad);
    }
    return localidades;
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

  bool _canEdit(Map<String, dynamic> localidad) {
    if (_userLevel == 3) return true;
    if (_userLevel <= 2) {
      // Verificar si la localidad fue creada hace menos de 2 horas
      final createdAt = localidad['createdAt'] != null
          ? (localidad['createdAt'] as Timestamp).toDate()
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

  void _imprimirListaLocalidades({required String tipo}) async {
    try {
      await LocalidadesPdfGenerator.generateAndSharePDF(
        context: context,
        localidades: localidadesFiltradas,
        titulo: 'Lista de Localidades',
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

  Future<bool?> _showDeleteConfirmationDialog(
      BuildContext context, String localidadNombre) async {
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
                                'Eliminar Localidad',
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
                              '¿Estás seguro de que deseas eliminar la localidad $localidadNombre?',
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
