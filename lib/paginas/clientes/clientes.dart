import '../../servicios_fb/fb_clientes.dart';
import 'package:flutter/material.dart';
import '../../paginas/clientes/cliente.dart'; // Asegúrate de importar tu modelo Cliente
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/clientes_pdf_generator.dart';
import '../../paginas/clientes/modal_clientes.dart';

class ClientePage extends StatefulWidget {
  const ClientePage({super.key});

  @override
  State<ClientePage> createState() => _ClientePageState();
}

class _ClientePageState extends State<ClientePage> {
  Future<List<Cliente>>? _clientesFuture;
  List<Cliente> _clientes = [];
  List<Cliente> _filteredClientes = [];
  final TextEditingController _searchController = TextEditingController();
  int _userLevel = 1; // Nivel por defecto
  String? _currentUserId;
  String? _currentUserName;
  bool _isGeneratingPDF = false; // Estado para controlar la generación del PDF

  @override
  void initState() {
    super.initState();
    _getUserLevel();
    _loadClientes();

    _searchController.addListener(_onSearchChanged);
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

  Future<void> _loadClientes() async {
    try {
      setState(() {
        _clientesFuture = mostrarClientes();
      });

      final clientes = await _clientesFuture;
      if (!mounted) return;

      setState(() {
        _clientes = clientes ?? [];
        _ordenarClientes(_clientes);
        _filteredClientes = List.from(_clientes);
      });
    } catch (e) {
      // Silently handle the error or log it if needed
    }
  }

  bool _canEdit(Cliente cliente) {
    if (_userLevel == 3) return true;
    if (_userLevel == 2) {
      // Verificar si el cliente fue creado hace menos de 2 horas
      final createdAt = cliente.createdAt;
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

  void _filterClientes(String query) {
    if (!mounted) return;

    setState(() {
      if (query.isEmpty) {
        _filteredClientes = List.from(_clientes);
      } else {
        _filteredClientes = _clientes.where((cliente) {
          return cliente.name.toLowerCase().contains(query.toLowerCase()) ||
              cliente.id.toLowerCase().contains(query.toLowerCase()) ||
              cliente.phone.toLowerCase().contains(query.toLowerCase()) ||
              cliente.email.toLowerCase().contains(query.toLowerCase()) ||
              cliente.locality.toLowerCase().contains(query.toLowerCase());
        }).toList();
      }
      _ordenarClientes(_filteredClientes);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, result) {
        if (!didPop) {
          Navigator.pop(context, _clientes.isNotEmpty);
        }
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
                'Clientes',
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
                            _filterClientes('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Cliente>>(
                future: _clientesFuture,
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
                                Icons.person,
                                size: 30,
                                color: Theme.of(context).primaryColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Cargando clientes...',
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
                  } else if (!snapshot.hasData || _filteredClientes.isEmpty) {
                    return const Center(
                        child: Text("No se encontraron resultados"));
                  }

                  return ListView.builder(
                    itemCount: _filteredClientes.length,
                    itemBuilder: (context, index) {
                      final cliente = _filteredClientes[index];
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
                            cliente.name,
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
                                'ID: ${cliente.id}',
                                style: TextStyle(
                                  fontSize: 14.0,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                'Localidad: ${cliente.locality}',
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
                              if (_canEdit(cliente))
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  color: Theme.of(context).colorScheme.primary,
                                  onPressed: () =>
                                      _showEditClientModal(context, cliente),
                                ),
                              if (_canDelete())
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  color: Theme.of(context).colorScheme.error,
                                  onPressed: () async {
                                    bool? confirmDelete =
                                        await _showDeleteConfirmationDialog(
                                            context, cliente.name);
                                    if (confirmDelete == true) {
                                      if (_currentUserId != null && _currentUserName != null) {
                                        await borrarCliente(
                                          cliente.uid,
                                          currentUserId: _currentUserId!,
                                          currentUserName: _currentUserName!,
                                        );
                                        if (mounted) {
                                          setState(() {
                                            _clientesFuture = mostrarClientes();
                                          });
                                          final updatedClientes =
                                              await _clientesFuture;
                                          if (mounted) {
                                            setState(() {
                                              _clientes = updatedClientes ?? [];
                                              _ordenarClientes(_clientes);
                                              _filteredClientes =
                                                  List.from(_clientes);
                                            });
                                          }
                                        }
                                      } else {
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Error de autenticación al eliminar.'),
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
                          onTap: () => _showClienteDetails(cliente),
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
                onPressed: _isGeneratingPDF ? null : () => _imprimirListaClientes(tipo: 'guardar'),
                backgroundColor: _isGeneratingPDF 
                    ? Colors.grey 
                    : Theme.of(context).colorScheme.primary,
                child: _isGeneratingPDF
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          Text(
                            'PDF',
                            style: TextStyle(fontSize: 10, color: Colors.white),
                          ),
                        ],
                      )
                    : Column(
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
                heroTag: 'agregarCliente',
                backgroundColor: Theme.of(context).colorScheme.primary,
                onPressed: () => _showAddClientModal(context),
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

  void _showClienteDetails(Cliente cliente) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          titlePadding: EdgeInsets.zero,
          title: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(15),
                topRight: Radius.circular(15),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    cliente.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildInfoRow(Icons.badge, 'ID', cliente.id),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.phone, 'Número', cliente.phone),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.email, 'Correo', cliente.email),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.location_on, 'Dirección', cliente.address),
                const SizedBox(height: 8),
                _buildInfoRow(
                    Icons.location_city, 'Localidad', cliente.locality),
              ],
            ),
          ),
          actions: <Widget>[
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: IconButton(
                      icon: Image.asset(
                        'assets/icon_bienes.png',
                        width: 50,
                        height: 50,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          "/bienes",
                          arguments: {'clientId': cliente.uid},
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Bienes',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.blue[700]),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(color: Colors.black),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(text: value),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<bool?> _showDeleteConfirmationDialog(
      BuildContext context, String clienteName) async {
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
                                'Eliminar Cliente',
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
                              '¿Estás seguro de que deseas eliminar a $clienteName?',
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

  void _showAddClientModal(BuildContext context) {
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
            child: const ModalClientes(),
          ),
        );
      },
    ).then((result) {
      if (result == true) {
        // Refrescar la lista de clientes
        setState(() {
          _clientesFuture = mostrarClientes();
        });
        _loadClientes(); // Recargar los datos
      }
    });
  }

  void _showEditClientModal(BuildContext context, Cliente cliente) {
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
            child: ModalClientes(
              clientData: cliente.toMap(),
            ),
          ),
        );
      },
    ).then((result) {
      if (result == true) {
        // Refrescar la lista de clientes
        setState(() {
          _clientesFuture = mostrarClientes();
        });
        _loadClientes(); // Recargar los datos
      }
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _ordenarClientes(List<Cliente> lista) {
    lista.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  void _imprimirListaClientes({required String tipo}) async {
    if (_isGeneratingPDF) return; // Evitar múltiples llamadas simultáneas
    
    // Determinar qué clientes usar para el PDF
    List<Cliente> clientesParaPDF;
    
    if (_searchController.text.isNotEmpty) {
      // Si hay filtro activo, usar los clientes filtrados
      clientesParaPDF = _filteredClientes;
    } else {
      // Si no hay filtro, usar todos los clientes
      clientesParaPDF = _clientes;
    }
    
    // Validar que hay clientes para generar el PDF
    if (clientesParaPDF.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No hay clientes para generar el PDF'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.fixed,
        ),
      );
      return;
    }
    
    // Mostrar notificación instantánea
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Preparando PDF'),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: const Duration(milliseconds: 1500),
        behavior: SnackBarBehavior.fixed,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
    
    setState(() {
      _isGeneratingPDF = true;
    });

    try {
      await ClientesPdfGenerator.generateAndSharePDF(
        context: context,
        clientes: clientesParaPDF,
        titulo: 'Lista de Clientes',
        tipo: tipo,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al generar el PDF: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.fixed,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingPDF = false;
        });
      }
    }
  }

  void _onSearchChanged() {
    if (mounted) {
      _filterClientes(_searchController.text);
    }
  }
}
