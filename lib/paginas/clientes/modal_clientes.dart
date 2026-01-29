import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../servicios_fb/fb_clientes.dart';
import '../../utils/modales_recibo_presupuesto.dart';
import '../../utils/validadores.dart';

class ModalClientes extends StatefulWidget {
  final Map<String, dynamic>? clientData;

  const ModalClientes({
    super.key,
    this.clientData,
  });

  @override
  State<ModalClientes> createState() => _ModalClientesState();
}

class _ModalClientesState extends State<ModalClientes> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController idController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  String? selectedLocalityId;
  String? selectedLocalityName;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  bool _isSaving = false;

  List<Map<String, dynamic>> localities = [];

  String _selectedPrefix = 'V';
  String? _cedulaError;

  String? _currentUserId;
  String? _currentUserName;

  @override
  void initState() {
    super.initState();
    selectedLocalityId = null;
    selectedLocalityName = null;
    _loadLocalities();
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

  Future<void> _loadLocalities() async {
    try {
      QuerySnapshot queryLocalidades =
          await FirebaseFirestore.instance.collection('localidad').get();

      if (mounted) {
        setState(() {
          localities = queryLocalidades.docs.map((doc) {
            return {
              "nombre": doc['nombre'],
              "uid": doc.id,
              "estado": doc['estado'] ?? 'No especificado',
            };
          }).toList();
          _isLoading = false;
        });

        // Cargar los datos del cliente después de cargar las localidades
        if (widget.clientData != null) {
          _cargarDatosExistentes();
        }
      }
    } catch (e) {
      debugPrint('Error cargando localidades: $e');
    }
  }

  void _cargarDatosExistentes() {
    final cliente = widget.clientData!;

    nameController.text = cliente['name'] ?? '';
    String fullId = cliente['id'] ?? '';
    idController.text = fullId.length > 1 ? fullId.substring(1) : '';
    _selectedPrefix = fullId.isNotEmpty ? fullId.substring(0, 1) : 'V';

    phoneController.text = cliente['phone'] ?? '';
    emailController.text = cliente['email'] ?? '';
    addressController.text = cliente['address'] ?? '';

    setState(() {
      String localityName = cliente['locality'] ?? '';

      // Buscar la localidad por nombre para obtener el ID
      final localidad = localities.firstWhere(
        (l) => l['nombre'] == localityName,
        orElse: () => localities.first,
      );

      selectedLocalityId = localidad['uid'];
      selectedLocalityName = localidad['nombre'];
    });
  }

  Widget _buildModalHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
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
            onPressed: () async {
              if (_formHasChanges()) {
                final shouldPop = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('¿Desea salir sin guardar?'),
                    content: const Text('Los cambios realizados se perderán.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancelar'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('Salir'),
                      ),
                    ],
                  ),
                );
                if (mounted && (shouldPop ?? false)) {
                  Navigator.of(context).pop();
                }
              } else {
                Navigator.of(context).pop();
              }
            },
          ),
          const SizedBox(width: 8),
          Text(
            widget.clientData != null ? 'Editar Cliente' : 'Agregar Cliente',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildModalHeader(),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Form(
              key: _formKey,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTextField(
                      nameController,
                      'Nombre Completo',
                      icon: Icons.person,
                      validator: (value) =>
                          validarNombre(value, nameController),
                    ),
                    _buildCedulaField(),
                    _buildPhoneField(),
                    _buildTextField(
                      emailController,
                      'Correo electrónico',
                      icon: Icons.email,
                      keyboardType: TextInputType.emailAddress,
                      validator: validarCorreo,
                    ),
                    _buildTextField(
                      addressController,
                      'Dirección',
                      icon: Icons.location_on,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor ingrese una dirección';
                        }
                        return null;
                      },
                    ),
                    _buildLocalitySelector(),
                    const SizedBox(height: 24),
                    _buildModalButtons(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhoneField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: phoneController,
        decoration: _buildInputDecoration(
          'Número de contacto',
          Icons.phone,
        ),
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          _PhoneNumberFormatter(),
        ],
        validator: (value) {
          final digitsOnly = value?.replaceAll(' ', '') ?? '';
          return validarTelefono(digitsOnly);
        },
        onChanged: (value) {
          setState(() {});
        },
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    IconData? icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: controller,
        decoration: _buildInputDecoration(label, icon ?? Icons.edit),
        keyboardType: keyboardType,
        validator: validator,
      ),
    );
  }

  Widget _buildLocalitySelector() {
    return SelectionModalField<Map<String, dynamic>>(
      title: 'Seleccionar Localidad',
      labelText: 'Localidad',
      searchHint: 'Buscar Localidad',
      icon: Icons.location_city,
      items: localities,
      selectedId: selectedLocalityId,
      getItemId: (locality) => locality['uid'],
      getItemTitle: (locality) => locality['nombre'],
      getItemSubtitle: (locality) => 'Estado: ${locality['estado']}',
      onSelect: (localidadId) {
        final localidad = localities.firstWhere(
          (l) => l['uid'] == localidadId,
          orElse: () => {'nombre': '', 'uid': ''},
        );
        setState(() {
          selectedLocalityId = localidadId;
          selectedLocalityName = localidad['nombre'];
        });
      },
      showInitialValue: true,
    );
  }

  Widget _buildModalButtons() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FloatingActionButton(
            heroTag: 'saveClient',
            onPressed: _isSaving ? null : _guardarCliente,
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: _isSaving
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.save, color: Colors.white),
                      Text(
                        'Guardar',
                        style: TextStyle(fontSize: 10, color: Colors.white),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(
        icon,
        color: Theme.of(context).colorScheme.primary,
        size: 22,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.primary,
          width: 2,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      isDense: true,
      labelStyle: const TextStyle(fontSize: 14),
    );
  }

  Widget _buildCedulaField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: idController,
        decoration: _buildInputDecoration('Documento', Icons.badge).copyWith(
          prefixIcon: _buildPrefixDropdown(),
          errorText: _cedulaError,
        ),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: _updateCedulaValue,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'El documento es obligatorio';
          }
          final fullValue = '$_selectedPrefix$value';
          return validarCedula(fullValue);
        },
      ),
    );
  }

  Widget _buildPrefixDropdown() {
    return SizedBox(
      width: 60,
      child: DropdownButtonHideUnderline(
        child: ButtonTheme(
          alignedDropdown: true,
          child: DropdownButton<String>(
            value: _selectedPrefix,
            icon: const Icon(Icons.arrow_drop_down, size: 20),
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            items: ['V', 'E', 'J', 'G', 'P'].map((String prefix) {
              return DropdownMenuItem<String>(
                value: prefix,
                child: Text(prefix),
              );
            }).toList(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                setState(() {
                  _selectedPrefix = newValue;
                });
                _updateCedulaValue(idController.text);
              }
            },
          ),
        ),
      ),
    );
  }

  void _updateCedulaValue(String value) async {
    final fullValue = '$_selectedPrefix$value';

    // Validar formato
    final formatError = validarCedula(fullValue);
    if (formatError != null) {
      setState(() => _cedulaError = formatError);
      return;
    }

    // Validar existencia si no es edición
    if (widget.clientData == null) {
      final existingError = await validarCedulaExistente(fullValue, context);
      if (mounted) {
        setState(() => _cedulaError = existingError);
      }
    }
  }

  Future<void> _guardarCliente() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor complete todos los campos correctamente.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_currentUserId == null || _currentUserName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo verificar el usuario. Intente de nuevo.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final fullId = '$_selectedPrefix${idController.text}';
      final phoneNumber = phoneController.text.replaceAll(' ', '');

      if (widget.clientData != null) {
        // Actualizar cliente existente
        await actualizarCliente(
          widget.clientData!['uid'],
          nameController.text,
          fullId,
          phoneNumber,
          selectedLocalityName!,
          emailController.text,
          addressController.text,
          currentUserId: _currentUserId!,
          currentUserName: _currentUserName!,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cliente actualizado exitosamente'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
          Navigator.of(context).pop(true);
        }
      } else {
        // Crear nuevo cliente
        await agregarCliente(
          nameController.text,
          fullId,
          phoneNumber,
          selectedLocalityName!,
          emailController.text,
          addressController.text,
          currentUserId: _currentUserId!,
          currentUserName: _currentUserName!,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cliente agregado exitosamente'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
          Navigator.of(context).pop(true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Verificar si hay cambios sin guardar
        if (_formHasChanges()) {
          final shouldPop = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('¿Desea salir sin guardar?'),
              content: const Text('Los cambios realizados se perderán.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Salir'),
                ),
              ],
            ),
          );
          return shouldPop ?? false;
        }
        return true;
      },
      child: _buildContent(),
    );
  }

  // Método para verificar si hay cambios sin guardar
  bool _formHasChanges() {
    if (widget.clientData == null) {
      // Para nuevo cliente, verificar si algún campo tiene contenido
      return nameController.text.isNotEmpty ||
          idController.text.isNotEmpty ||
          phoneController.text.isNotEmpty ||
          emailController.text.isNotEmpty ||
          addressController.text.isNotEmpty ||
          selectedLocalityName != null;
    } else {
      // Para cliente existente, comparar con valores originales
      final cliente = widget.clientData!;
      return nameController.text != cliente['name'] ||
          '$_selectedPrefix${idController.text}' != cliente['id'] ||
          phoneController.text.replaceAll(' ', '') != cliente['phone'] ||
          emailController.text != cliente['email'] ||
          addressController.text != cliente['address'] ||
          selectedLocalityName != cliente['locality'];
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    idController.dispose();
    phoneController.dispose();
    emailController.dispose();
    addressController.dispose();
    super.dispose();
  }
}

class _PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Solo permitir dígitos
    final digitsOnly = newValue.text.replaceAll(RegExp(r'\D'), '');

    // Construir el texto formateado
    final buffer = StringBuffer();
    for (int i = 0; i < digitsOnly.length; i++) {
      if (i == 4 || i == 7) {
        buffer.write(' '); // Espacio como separador visual
      }
      buffer.write(digitsOnly[i]);
    }

    final formattedText = buffer.toString();

    return TextEditingValue(
      text: formattedText,
      selection: TextSelection.collapsed(
        offset: formattedText.length,
      ),
    );
  }
}
