import 'package:flutter/material.dart';
import 'agregar_tipo_bien.dart';
import 'editar_tipo_bien.dart';
import '../../../servicios_fb/fb_bienes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../utils/tipos_bien_pdf_generator.dart';

class TiposBienes extends StatefulWidget {
  const TiposBienes({super.key});

  @override
  TiposBienesState createState() => TiposBienesState();
}

class TiposBienesState extends State<TiposBienes> {
  List<dynamic> tiposBien = [];
  List<dynamic> tiposBienFiltrados = [];
  final TextEditingController _searchController = TextEditingController();
  int _userLevel = 1; // Nivel por defecto
  String? _currentUserId;
  String? _currentUserName;

  @override
  void initState() {
    super.initState();
    _getUserLevel();
    loadTiposBien();
    _searchController.addListener(_filtrarTiposBien);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filtrarTiposBien() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        tiposBienFiltrados = List.from(tiposBien);
      } else {
        tiposBienFiltrados = tiposBien
            .where((tipo) =>
                tipo['nombre'].toString().toLowerCase().contains(query))
            .toList();
        _ordenarLista(tiposBienFiltrados);
      }
    });
  }

  void _ordenarLista(List<dynamic> lista) {
    lista.sort((a, b) => a['nombre']
        .toString()
        .toLowerCase()
        .compareTo(b['nombre'].toString().toLowerCase()));
  }

  Future<void> loadTiposBien() async {
    final data = await mostrarTiposBien();
    if (mounted) {
      setState(() {
        tiposBien = data;
        _ordenarLista(tiposBien);
        tiposBienFiltrados = List.from(tiposBien);
      });
    }
  }

  void mostrarEditarTipoBienModal(BuildContext context, String uid) {
    final tipoBien = tiposBien.firstWhere((tipo) => tipo['uid'] == uid);
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: EditarTipoBienModal(
          nombreActual: tipoBien['nombre'],
          onGuardar: (nuevoNombre) async {
            await db
                .collection("tipo_bien")
                .doc(uid)
                .update({"nombre": nuevoNombre});
            if (mounted) {
              setState(() {
                loadTiposBien();
              });
            }
          },
        ),
      ),
    );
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
  bool _canEdit(Map<String, dynamic> tipoBien) {
    if (_userLevel == 3) return true;
    if (_userLevel <= 2) {
      final createdAt = tipoBien['createdAt'] != null
          ? (tipoBien['createdAt'] as Timestamp).toDate()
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

  void _imprimirListaTiposBien({required String tipo}) async {
    try {
      await TiposBienPdfGenerator.generateAndSharePDF(
        context: context,
        tiposBien: tiposBienFiltrados,
        titulo: 'Lista de Tipos de Bienes',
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
                                'Eliminar Tipo de Bien',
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
                              '¿Estás seguro de que deseas eliminar el tipo de bien $tipoBienNombre?',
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
              'Tipos de Bienes',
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
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _filtrarTiposBien();
                        },
                      )
                    : null,
              ),
            ),
          ),
          // Lista de tipos de bienes
          Expanded(
            child: tiposBienFiltrados.isEmpty && _searchController.text.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : tiposBienFiltrados.isEmpty
                    ? const Center(
                        child: Text('No se encontraron resultados'),
                      )
                    : ListView.builder(
                        itemCount: tiposBienFiltrados.length,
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
                                tiposBienFiltrados[index]['nombre'],
                                style: const TextStyle(
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_canEdit(tiposBienFiltrados[index]))
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      onPressed: () {
                                        mostrarEditarTipoBienModal(context,
                                            tiposBienFiltrados[index]['uid']);
                                      },
                                    ),
                                  if (_canDelete())
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      color:
                                          Theme.of(context).colorScheme.error,
                                      onPressed: () async {
                                        final String nombre =
                                            tiposBienFiltrados[index]['nombre'];
                                        final String uid =
                                            tiposBienFiltrados[index]['uid'];

                                        final bool? confirmDelete =
                                            await _showDeleteConfirmationDialog(
                                          context,
                                          nombre,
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
                                            await borrarTipoBien(
                                              uid,
                                              currentUserId: _currentUserId!,
                                              currentUserName: _currentUserName!,
                                            );
                                            if (mounted) {
                                              setState(() {
                                                tiposBien.removeWhere((tipo) =>
                                                    tipo['uid'] == uid);
                                                _filtrarTiposBien();
                                              });
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                      "$nombre eliminado correctamente"),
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
                                                      "Error al eliminar el tipo de bien"),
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
                  onPressed: () => _imprimirListaTiposBien(tipo: 'guardar'),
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
                  heroTag: 'agregarTipoBien',
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => Dialog(
                        child: AgregarTipoBienModal(
                          onAgregarTipoBien: (nombre) async {
                            if (_currentUserId == null || _currentUserName == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Error de autenticación al agregar.'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }
                            await agregarTipoBien(
                              nombre,
                              currentUserId: _currentUserId!,
                              currentUserName: _currentUserName!,
                            );
                            if (mounted) {
                              loadTiposBien();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content:
                                      Text("$nombre agregado exitosamente"),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          },
                        ),
                      ),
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
}
