import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:servicios_nissi/servicios_fb/fb_usuarios.dart';
import 'dart:async';
import '../utils/usuarios_pdf_generator.dart';
import '../servicios_fb/fb_account_locks.dart';

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key});

  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  late StreamSubscription<QuerySnapshot> _usuariosSubscription;
  late StreamSubscription<QuerySnapshot> _lockedAccountsSubscription;
  List<Map<String, dynamic>> usuarios = [];
  List<Map<String, dynamic>> usuariosFiltrados = [];
  List<Map<String, dynamic>> pendingUsers = [];
  Map<String, Map<String, dynamic>> lockedAccounts = {}; // email -> lock data
  final TextEditingController _searchController = TextEditingController();
  bool _isGeneratingPDF = false;

  String? _currentUserId;
  String? _currentUserName;

  @override
  void initState() {
    super.initState();
    _usuariosSubscription = FirebaseFirestore.instance
        .collection('usuarios')
        .snapshots()
        .listen((snapshot) {
      final listaUsuarios = snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data();
        data['uid'] = doc.id;
        return data;
      }).toList();

      if (mounted) {
        setState(() {
          usuarios = listaUsuarios;
          _ordenarLista(usuarios);
          usuariosFiltrados = List.from(usuarios);
          pendingUsers = listaUsuarios
              .where((user) => !user.containsKey('aprobado'))
              .toList();
        });
      }
    });

    // Suscribirse a cuentas bloqueadas
    _lockedAccountsSubscription = getAllLockedAccounts().listen(
      (snapshot) {
        debugPrint(
            '📊 Locked accounts snapshot received: ${snapshot.docs.length} documents');
        if (mounted) {
          setState(() {
            lockedAccounts = {};
            for (var doc in snapshot.docs) {
              final data = doc.data() as Map<String, dynamic>;
              lockedAccounts[doc.id] = data;
              debugPrint('🔒 Locked account found: ${doc.id}');
            }
            debugPrint(
                '✅ Total locked accounts in map: ${lockedAccounts.length}');
          });
        }
      },
      onError: (error) {
        debugPrint('❌ Error loading locked accounts: $error');
      },
    );

    _searchController.addListener(_filtrarUsuarios);
    _loadUserData();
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

  @override
  void dispose() {
    _usuariosSubscription.cancel();
    _lockedAccountsSubscription.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _filtrarUsuarios() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        usuariosFiltrados = List.from(usuarios);
      } else {
        usuariosFiltrados = usuarios
            .where((usuario) =>
                usuario['nombre'].toString().toLowerCase().contains(query) ||
                usuario['email'].toString().toLowerCase().contains(query))
            .toList();
        _ordenarLista(usuariosFiltrados);
      }
    });
  }

  void _ordenarLista(List<dynamic> lista) {
    lista.sort((a, b) => a['nombre']
        .toString()
        .toLowerCase()
        .compareTo(b['nombre'].toString().toLowerCase()));
  }

  void _generarPDF() async {
    if (_isGeneratingPDF) {
      return; // Prevent multiple simultaneous PDF generations
    }

    // Validate that there are users to generate PDF for
    if (usuariosFiltrados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No hay usuarios para generar el PDF'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.fixed,
        ),
      );
      return;
    }

    // Show loading notification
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

    // Set generating state
    setState(() {
      _isGeneratingPDF = true;
    });

    try {
      await UsuariosPdfGenerator.generateAndSharePDF(
        context: context,
        usuarios: usuariosFiltrados,
        titulo: 'Lista de Usuarios',
        tipo: 'Usuarios',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar PDF: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.fixed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingPDF = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, pendingUsers.isNotEmpty);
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
                'Usuarios',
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
                            _filtrarUsuarios();
                          },
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: usuariosFiltrados.isEmpty && _searchController.text.isEmpty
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
                                Icons.person,
                                size: 30,
                                color: Theme.of(context).primaryColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Cargando usuarios...',
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : usuariosFiltrados.isEmpty
                      ? const Center(
                          child: Text('No se encontraron resultados'),
                        )
                      : ListView.builder(
                          itemCount: usuariosFiltrados.length,
                          itemBuilder: (context, index) {
                            final usuario = usuariosFiltrados[index];
                            final bool needsApproval =
                                usuario['aprobado'] == null ||
                                    usuario['aprobado'] == false;
                            final String userEmail =
                                (usuario['email'] ?? '').toLowerCase();
                            final bool isLocked =
                                lockedAccounts.containsKey(userEmail);

                            // Debug logging
                            if (isLocked) {
                              debugPrint(
                                  '🔴 User ${usuario['nombre']} ($userEmail) is LOCKED');
                            }

                            return Card(
                              elevation: 4,
                              margin: const EdgeInsets.symmetric(
                                  vertical: 6, horizontal: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: isLocked
                                    ? BorderSide(color: Colors.red, width: 2)
                                    : BorderSide.none,
                              ),
                              color: needsApproval
                                  ? Color(0xFFFFEBEE)
                                  : isLocked
                                      ? Color(0xFFFFEEEE)
                                      : Colors.white,
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                leading: isLocked
                                    ? Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Colors.red.shade100,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Icon(
                                          Icons.lock,
                                          color: Colors.red,
                                          size: 24,
                                        ),
                                      )
                                    : null,
                                title: Text(
                                  usuario['nombre'] ?? 'Nombre no disponible',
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
                                      usuario['email'] ?? 'Email no disponible',
                                      style: TextStyle(
                                        fontSize: 14.0,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    Text(
                                      obtenerDescripcionNivel(
                                          usuario['nivel'] ?? 1),
                                      style: TextStyle(
                                        fontSize: 14.0,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    if (isLocked)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Row(
                                          children: [
                                            Icon(Icons.warning,
                                                size: 14, color: Colors.red),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                'Cuenta bloqueada',
                                                style: TextStyle(
                                                  fontSize: 12.0,
                                                  color: Colors.red,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isLocked)
                                      IconButton(
                                        icon: const Icon(Icons.lock_open),
                                        color: Colors.green,
                                        tooltip: 'Desbloquear cuenta',
                                        onPressed: () => _unlockAccount(
                                            userEmail,
                                            usuario['nombre'] ?? 'Usuario'),
                                      ),
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      onPressed: () => _editUser(usuario),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      color:
                                          Theme.of(context).colorScheme.error,
                                      onPressed: () => _deleteUser(
                                          usuario['uid'],
                                          usuario['nombre'] ?? 'Usuario'),
                                    ),
                                  ],
                                ),
                                onTap: needsApproval
                                    ? () => _mostrarDialogoAprobacion(usuario)
                                    : null,
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
        floatingActionButton: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            FloatingActionButton(
              heroTag: 'generarPDF',
              backgroundColor: usuariosFiltrados.isEmpty || _isGeneratingPDF
                  ? Colors.grey
                  : Theme.of(context).colorScheme.primary,
              onPressed: usuariosFiltrados.isEmpty || _isGeneratingPDF
                  ? null
                  : _generarPDF,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _isGeneratingPDF
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.picture_as_pdf, color: Colors.white),
                  Text(
                    'PDF',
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

  void _editUser(Map<String, dynamic> user) {
    final TextEditingController nameController =
        TextEditingController(text: user['nombre']);
    final TextEditingController emailController =
        TextEditingController(text: user['email']);
    int selectedLevel = user['nivel'] ?? 1;
    bool isLoading = false;
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();

    showDialog(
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
                          color: Theme.of(context).colorScheme.primary,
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
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            Flexible(
                              child: Text(
                                'Editar Usuario',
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
                        child: Form(
                          key: formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextFormField(
                                controller: nameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  labelText: 'Nombre *',
                                  prefixIcon: Icon(Icons.person,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        width: 2),
                                  ),
                                  errorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: Colors.red, width: 2),
                                  ),
                                  focusedErrorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: Colors.red, width: 2),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'El nombre es obligatorio';
                                  }
                                  return null;
                                },
                                onChanged: (value) {
                                  // Auto-capitalize first letter of each word
                                  if (value.isNotEmpty) {
                                    final words = value.split(' ');
                                    final capitalizedWords = words.map((word) {
                                      if (word.isEmpty) return word;
                                      return word[0].toUpperCase() +
                                          word.substring(1).toLowerCase();
                                    }).join(' ');

                                    if (capitalizedWords != value) {
                                      nameController.value = TextEditingValue(
                                        text: capitalizedWords,
                                        selection: TextSelection.collapsed(
                                            offset: capitalizedWords.length),
                                      );
                                    }
                                  }
                                },
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: InputDecoration(
                                  labelText: 'Correo electrónico *',
                                  prefixIcon: Icon(Icons.email,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        width: 2),
                                  ),
                                  errorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: Colors.red, width: 2),
                                  ),
                                  focusedErrorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: Colors.red, width: 2),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'El correo electrónico es obligatorio';
                                  }
                                  if (!RegExp(
                                          r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                                      .hasMatch(value.trim())) {
                                    return 'Ingresa un correo electrónico válido';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<int>(
                                initialValue: selectedLevel,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Nivel de privilegios',
                                  prefixIcon: Icon(Icons.admin_panel_settings,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        width: 2),
                                  ),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 1,
                                    child: Text(
                                      obtenerDescripcionNivel(1),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 2,
                                    child: Text(
                                      obtenerDescripcionNivel(2),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 3,
                                    child: Text(
                                      obtenerDescripcionNivel(3),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    selectedLevel = value!;
                                  });
                                },
                              ),
                              const SizedBox(height: 20),
                              FloatingActionButton(
                                heroTag: 'editarUsuario',
                                backgroundColor:
                                    Theme.of(context).colorScheme.primary,
                                onPressed: isLoading
                                    ? null
                                    : () async {
                                        // Validate form before saving
                                        if (!formKey.currentState!.validate()) {
                                          return;
                                        }

                                        setState(() => isLoading = true);
                                        final navigator = Navigator.of(context);

                                        try {
                                          // Verificar si el email ya existe en otro usuario
                                          String newEmail =
                                              emailController.text.trim();
                                          if (newEmail != user['email']) {
                                            bool emailExists =
                                                await _checkEmailExists(
                                                    newEmail);
                                            if (emailExists) {
                                              navigator
                                                  .pop(); // Cerrar el diálogo primero
                                              if (mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                        'Ya existe un usuario registrado con este correo electrónico'),
                                                    backgroundColor:
                                                        Colors.orange,
                                                    duration:
                                                        Duration(seconds: 4),
                                                  ),
                                                );
                                              }
                                              setState(() => isLoading = false);
                                              return;
                                            }
                                          }

                                          await actualizarUsuario(
                                            user['uid'],
                                            {
                                              'nombre':
                                                  nameController.text.trim(),
                                              'email': newEmail,
                                              'nivel': selectedLevel,
                                            },
                                            currentUserId: _currentUserId!,
                                            currentUserName: _currentUserName!,
                                          );

                                          navigator
                                              .pop(); // Cerrar el diálogo primero
                                          if (mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                    'Usuario actualizado exitosamente'),
                                                backgroundColor: Colors.green,
                                                duration: Duration(seconds: 3),
                                              ),
                                            );
                                          }
                                        } catch (e) {
                                          navigator
                                              .pop(); // Cerrar el diálogo primero
                                          if (mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                    'Error al actualizar usuario: ${e.toString()}'),
                                                backgroundColor: Colors.red,
                                                duration:
                                                    const Duration(seconds: 4),
                                              ),
                                            );
                                          }
                                          setState(() => isLoading = false);
                                        }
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
                                        : const Icon(Icons.save,
                                            color: Colors.white),
                                    const Text(
                                      'Guardar',
                                      style: TextStyle(
                                          fontSize: 10, color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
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

  void _deleteUser(String userId, String nombreUsuario) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        bool isLoading = false;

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
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            Flexible(
                              child: Text(
                                'Eliminar Usuario',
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
                              '¿Estás seguro de que deseas eliminar a $nombreUsuario?',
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
                                  heroTag: 'confirmarBorrado',
                                  backgroundColor:
                                      Theme.of(context).colorScheme.error,
                                  onPressed: isLoading
                                      ? null
                                      : () async {
                                          setState(() => isLoading = true);
                                          final scaffoldMessenger =
                                              ScaffoldMessenger.of(context);
                                          Navigator.of(context)
                                              .pop(); // Cerrar el diálogo primero

                                          try {
                                            await borrarUsuario(
                                              userId,
                                              currentUserId: _currentUserId!,
                                              currentUserName:
                                                  _currentUserName!,
                                            );

                                            if (mounted) {
                                              // Verificar si el widget sigue montado
                                              scaffoldMessenger.showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                      'Usuario eliminado exitosamente'),
                                                  backgroundColor: Colors.green,
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              // Verificar si el widget sigue montado
                                              scaffoldMessenger.showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                      'Error al eliminar usuario: $e'),
                                                  backgroundColor: Colors.red,
                                                ),
                                              );
                                            }
                                          }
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

  void _unlockAccount(String email, String userName) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        bool isLoading = false;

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
                          color: Colors.green,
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
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            Flexible(
                              child: Text(
                                'Desbloquear Cuenta',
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
                              Icons.lock_open,
                              size: 60,
                              color: Colors.green,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '¿Desbloquear cuenta?',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Se desbloqueará la cuenta de:',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              userName,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              email,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            FloatingActionButton(
                              heroTag: 'desbloquearCuenta',
                              backgroundColor: Colors.green,
                              onPressed: isLoading
                                  ? null
                                  : () async {
                                      setState(() => isLoading = true);
                                      final navigator = Navigator.of(context);
                                      final scaffoldMessenger =
                                          ScaffoldMessenger.of(context);

                                      try {
                                        await desbloquearCuenta(
                                          email,
                                          currentUserId: _currentUserId!,
                                          currentUserName: _currentUserName!,
                                        );

                                        navigator.pop();
                                        if (mounted) {
                                          scaffoldMessenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  'Cuenta desbloqueada exitosamente'),
                                              backgroundColor: Colors.green,
                                              duration: Duration(seconds: 3),
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        navigator.pop();
                                        if (mounted) {
                                          scaffoldMessenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  'Error al desbloquear cuenta: ${e.toString()}'),
                                              backgroundColor: Colors.red,
                                              duration: Duration(seconds: 4),
                                            ),
                                          );
                                        }
                                      }
                                    },
                              child: isLoading
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.lock_open,
                                      color: Colors.white,
                                      size: 32,
                                    ),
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

  void _mostrarDialogoAprobacion(Map<String, dynamic> usuario) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        bool isLoading = false;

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
                          color: Theme.of(context).colorScheme.primary,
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
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            Flexible(
                              child: Text(
                                'Aprobar Usuario',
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
                              Icons.person_add,
                              color: Theme.of(context).colorScheme.primary,
                              size: 48,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '¿Deseas aprobar a ${usuario['nombre']}?',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'El usuario podrá acceder al sistema una vez aprobado',
                              textAlign: TextAlign.center,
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
                                  heroTag: 'cancelarAprobacion',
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
                                  heroTag: 'confirmarAprobacion',
                                  backgroundColor:
                                      Theme.of(context).colorScheme.primary,
                                  onPressed: isLoading
                                      ? null
                                      : () async {
                                          setState(() => isLoading = true);
                                          try {
                                            await aprobarUsuario(
                                              usuario['uid'],
                                              currentUserId: _currentUserId!,
                                              currentUserName:
                                                  _currentUserName!,
                                            );

                                            if (mounted) {
                                              Navigator.of(context).pop();
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                      '${usuario['nombre']} ha sido aprobado.'),
                                                  backgroundColor: Colors.green,
                                                  duration: const Duration(
                                                      seconds: 3),
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              Navigator.of(context)
                                                  .pop(); // Cerrar el diálogo primero
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                      'Error al aprobar usuario: $e'),
                                                  backgroundColor: Colors.red,
                                                  duration: const Duration(
                                                      seconds: 4),
                                                ),
                                              );
                                            }
                                          }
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
                                          : const Icon(Icons.check,
                                              color: Colors.white),
                                      const Text(
                                        'Aprobar',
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

  Future<bool> _checkEmailExists(String email) async {
    try {
      // Buscar en la colección de usuarios si ya existe un documento con este email
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('usuarios')
          .where('email', isEqualTo: email.toLowerCase().trim())
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error al verificar email: $e');
      // En caso de error, asumir que no existe para permitir la actualización
      return false;
    }
  }

  String obtenerDescripcionNivel(int nivel) {
    switch (nivel) {
      case 1:
        return 'Nivel 1 - Básico';
      case 2:
        return 'Nivel 2 - Intermedio';
      case 3:
        return 'Nivel 3 - Administrador';
      default:
        return 'Sin nivel asignado';
    }
  }
}
