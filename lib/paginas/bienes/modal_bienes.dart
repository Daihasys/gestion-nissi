import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../servicios_fb/fb_bienes.dart';
import '../../utils/modales_recibo_presupuesto.dart';

class ModalBienes extends StatefulWidget {
  final Map<String, dynamic>? bienData;
  final String clientId;

  const ModalBienes({
    super.key,
    this.bienData,
    required this.clientId,
  });

  @override
  State<ModalBienes> createState() => _ModalBienesState();
}

class _ModalBienesState extends State<ModalBienes> {
  final TextEditingController serialController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController timeInServiceController = TextEditingController();
  final TextEditingController direccionController = TextEditingController();
  final TextEditingController typeController = TextEditingController();

  DateTime? selectedNextMaintenance;
  String? selectedTypeId;
  String? selectedStatus = 'Activo';
  String? selectedLocalityId;
  String? selectedLocalityName;
  XFile? pickedFile;
  String? imageUrl;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  bool _isSaving = false;

  List<Map<String, dynamic>> localities = [];
  List<Map<String, dynamic>> typesOfGoods = [];
  final _fbBienes = FbBienes();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    selectedStatus = 'Activo';
    selectedTypeId = null;
    cargarDatos();
    if (widget.bienData != null) {
      _cargarDatosExistentes();
    }
  }

  Future<void> cargarDatos() async {
    try {
      await Future.wait([
        cargarLocalidades(),
        cargarTiposDeBienes(),
      ]);
    } catch (e) {
      debugPrint('Error cargando datos: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _cargarDatosExistentes() {
    final bien = widget.bienData!;
    serialController.text = bien['serial'] ?? '';
    descriptionController.text = bien['descripcion'] ?? '';
    timeInServiceController.text = bien['tiempoEnServicio'] ?? '';
    direccionController.text = bien['direccion'] ?? '';
    selectedTypeId = bien['tipoBienId'];
    selectedStatus = bien['estado'] ?? 'Activo';
    selectedLocalityId = bien['localidadId'];
    selectedLocalityName = bien['localidad'];
    imageUrl = bien['imagenUrl'];

    if (bien['proximoMantenimiento'] != null) {
      if (bien['proximoMantenimiento'] is Timestamp) {
        selectedNextMaintenance =
            (bien['proximoMantenimiento'] as Timestamp).toDate();
      } else if (bien['proximoMantenimiento'] is String) {
        selectedNextMaintenance =
            DateTime.tryParse(bien['proximoMantenimiento']);
      }
    }
  }

  Future<void> cargarLocalidades() async {
    try {
      QuerySnapshot queryLocalidades =
          await FirebaseFirestore.instance.collection('localidad').get();
      setState(() {
        localities = queryLocalidades.docs.map((doc) {
          return {
            "nombre": doc['nombre'],
            "uid": doc.id,
            "estado": doc['estado'] ?? 'No especificado',
          };
        }).toList();
      });
    } catch (e) {
      debugPrint('Error al cargar localidades: $e');
    }
  }

  Future<void> cargarTiposDeBienes() async {
    try {
      QuerySnapshot queryTiposBien =
          await FirebaseFirestore.instance.collection('tipo_bien').get();

      if (mounted) {
        setState(() {
          typesOfGoods = queryTiposBien.docs.map((doc) {
            return {
              "nombre": doc['nombre'] ?? '',
              "uid": doc.id,
            };
          }).toList();

          if (selectedTypeId == null && typesOfGoods.isNotEmpty) {
            selectedTypeId = typesOfGoods[0]['uid'];
          }
        });
      }
    } catch (e) {
      debugPrint('Error al cargar tipos de bienes: $e');
    }
  }

  Future<void> _crearBien() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await _fbBienes.agregarBien(
      tipo: selectedTypeId!,
      serial: serialController.text,
      descripcion: descriptionController.text,
      estado: selectedStatus,
      direccion: direccionController.text,
      localidadId: selectedLocalityId!,
      clientId: widget.clientId,
      imagen: pickedFile?.path,
      currentUserId: user.uid,
      currentUserName: user.displayName ?? 'Usuario',
    );
  }

  Future<void> _actualizarBien() async {
    final String clientId = widget.clientId;
    final String bienId = widget.bienData!['uid'];

    Map<String, dynamic> updateData = {
      "descripcion": descriptionController.text,
      "estado": selectedStatus ?? 'Activo',
      "localidad": selectedLocalityName,
      "localidadId": selectedLocalityId,
      "direccion": direccionController.text,
      "serial": serialController.text,
      "tipoBienId": selectedTypeId,
    };

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await _fbBienes.actualizarBien(
      clientId,
      bienId,
      updateData,
      currentUserId: user.uid,
      currentUserName: user.displayName ?? 'Usuario',
    );
  }

  void _guardarBien() async {
    if (_formKey.currentState!.validate()) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Error de autenticación. No se puede guardar.'),
          backgroundColor: Colors.red,
        ));
        return;
      }

      setState(() {
        _isSaving = true;
      });

      try {
        if (widget.bienData == null) {
          // Agregar nuevo bien
          await _fbBienes.agregarBien(
            tipo: selectedTypeId!,
            serial: serialController.text,
            descripcion: descriptionController.text,
            estado: selectedStatus,
            direccion: direccionController.text,
            localidadId: selectedLocalityId!,
            clientId: widget.clientId,
            imagen: pickedFile?.path,
            currentUserId: user.uid,
            currentUserName: user.displayName ?? 'Usuario',
          );
        } else {
          // Actualizar bien existente
          Map<String, dynamic> updatedData = {
            'tipoBienId': selectedTypeId,
            'serial': serialController.text,
            'descripcion': descriptionController.text,
            'estado': selectedStatus,
            'direccion': direccionController.text,
            'localidadId': selectedLocalityId,
          };
          await _fbBienes.actualizarBien(
            widget.clientId,
            widget.bienData!['uid'],
            updatedData,
            currentUserId: user.uid,
            currentUserName: user.displayName ?? 'Usuario',
          );
        }

        if (mounted) {
          Navigator.of(context).pop(true); // Indicar que se guardó con éxito
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al guardar el bien: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isSaving = false;
          });
        }
      }
    }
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
                    _buildTipoBienDropdown(),
                    const SizedBox(height: 12),
                    _buildTextField(
                      serialController,
                      'Serial',
                      icon: Icons.qr_code,
                    ),
                    const SizedBox(height: 12),
                    _buildExpandableTextField(
                      descriptionController,
                      'Descripción',
                      icon: Icons.description,
                      required: true,
                    ),
                    const SizedBox(height: 12),
                    _buildDropdownEstado(),
                    const SizedBox(height: 12),
                    _buildLocalitySelector(),
                    const SizedBox(height: 12),
                    _buildExpandableTextField(
                      direccionController,
                      'Dirección',
                      icon: Icons.location_on,
                      required: true,
                    ),
                    if (_mostrarImagen() is! SizedBox) ...[
                      const SizedBox(height: 12),
                      _mostrarImagen(),
                    ],
                    const SizedBox(height: 24),
                    _buildModalButtons(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModalHeader() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(15),
          topRight: Radius.circular(15),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
            onPressed: () => Navigator.of(context).pop(),
          ),
          Text(
            widget.bienData != null ? 'Editar Bien' : 'Agregar Bien',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Future<void> _seleccionarImagen() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => pickedFile = image);
    }
  }

  Widget _mostrarImagen() {
    if (pickedFile != null) {
      return Image.file(File(pickedFile!.path), height: 200, width: 200);
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      return Image.network(imageUrl!, height: 200, width: 200);
    }
    return const SizedBox.shrink();
  }

  Widget _buildExpandableTextField(
    TextEditingController controller,
    String label, {
    IconData? icon,
    bool required = false,
  }) {
    return TextFormField(
      controller: controller,
      minLines: 1,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      decoration: _buildInputDecoration(label, icon ?? Icons.edit),
      validator: required
          ? (value) {
              if (value == null || value.isEmpty) {
                return 'Este campo es requerido';
              }
              return null;
            }
          : null,
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String labelText, {
    IconData? icon,
    int? maxLines,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines ?? 1,
      decoration: _buildInputDecoration(labelText, icon ?? Icons.edit),
    );
  }

  Widget _buildTipoBienDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: selectedTypeId,
      decoration: _buildInputDecoration('Tipo de Bien', Icons.category),
      items: typesOfGoods.map((tipo) {
        return DropdownMenuItem<String>(
          value: tipo['uid'],
          child: Text(tipo['nombre'] ?? ''),
        );
      }).toList(),
      onChanged: (String? newValue) {
        if (newValue != null) {
          setState(() {
            selectedTypeId = newValue;
          });
        }
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Por favor seleccione un tipo de bien';
        }
        return null;
      },
      isExpanded: true,
    );
  }

  Widget _buildDropdownEstado() {
    return DropdownButtonFormField<String>(
      initialValue: selectedStatus,
      decoration: _buildInputDecoration('Estado', Icons.check_circle),
      items: const [
        DropdownMenuItem(
          value: 'Activo',
          child: Text('Activo'),
        ),
        DropdownMenuItem(
          value: 'Inactivo',
          child: Text('Inactivo'),
        ),
        DropdownMenuItem(
          value: 'En Mantenimiento',
          child: Text('En Mantenimiento'),
        ),
      ],
      onChanged: (String? newValue) {
        if (newValue != null) {
          setState(() {
            selectedStatus = newValue;
          });
        }
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Por favor seleccione un estado';
        }
        return null;
      },
    );
  }

  Widget _buildDateSelector() {
    return TextFormField(
      readOnly: true,
      onTap: () async {
        final DateTime? picked = await showDatePicker(
          context: context,
          initialDate: selectedNextMaintenance ?? DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
        );
        if (picked != null) {
          setState(() => selectedNextMaintenance = picked);
        }
      },
      decoration:
          _buildInputDecoration('Próximo mantenimiento', Icons.calendar_today),
      controller: TextEditingController(
        text: selectedNextMaintenance == null
            ? 'Seleccionar fecha'
            : DateFormat('dd/MM/yyyy').format(selectedNextMaintenance!),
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
      showInitialValue: widget.bienData != null,
    );
  }

  Widget _buildModalButtons() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          FloatingActionButton(
            heroTag: 'selectImage',
            onPressed: _seleccionarImagen,
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_a_photo, color: Colors.white),
                Text(
                  'Imagen',
                  style: TextStyle(fontSize: 10, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          FloatingActionButton(
            heroTag: 'saveBien',
            onPressed: _isSaving ? null : _guardarBien,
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

  // Agregar este método para la decoración común
  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(
        icon,
        color: Theme.of(context).colorScheme.primary,
        size: 22, // Icono más pequeño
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
        vertical: 12, // Reducido de 16 a 12
      ),
      isDense: true, // Hace el campo más compacto
      labelStyle: const TextStyle(fontSize: 14), // Etiqueta más pequeña
    );
  }

  @override
  Widget build(BuildContext context) {
    return _buildContent();
  }
}
