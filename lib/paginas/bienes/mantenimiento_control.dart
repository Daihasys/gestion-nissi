import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../servicios_fb/fb_servicios.dart';

class MantenimientoControl extends StatelessWidget {
  final Map<String, dynamic> bien;
  final String clientId;
  final FirebaseFirestore db = FirebaseFirestore.instance;

  MantenimientoControl({
    super.key,
    required this.bien,
    required this.clientId,
  });

  Future<void> _agregarMantenimiento({
    required String tipo,
    required String descripcion,
    required DateTime ultimoMantenimiento,
    required DateTime proximoMantenimiento,
  }) async {
    try {
      await db
          .collection('cliente')
          .doc(clientId)
          .collection('bienes')
          .doc(bien['uid'])
          .collection('mantenimientos')
          .add({
        'tipo': tipo,
        'descripcion': descripcion,
        'ultimoMantenimiento': Timestamp.fromDate(ultimoMantenimiento),
        'proximoMantenimiento': Timestamp.fromDate(proximoMantenimiento),
        'notificacionesActivas': true,
        'createdAt': Timestamp.now(),
      });
    } catch (e) {
      debugPrint('Error al agregar mantenimiento: $e');
      rethrow;
    }
  }

  void _showMaintenanceFormModal(
    BuildContext context, {
    DocumentSnapshot?
        mantenimientoDoc, // null para nuevo, documento para editar
  }) {
    final bool isEditing = mantenimientoDoc != null;
    final mantenimiento =
        isEditing ? mantenimientoDoc.data() as Map<String, dynamic> : null;

    final TextEditingController tipoController =
        TextEditingController(text: mantenimiento?['tipo'] ?? '');
    final TextEditingController descripcionController =
        TextEditingController(text: mantenimiento?['descripcion'] ?? '');
    DateTime ultimoMantenimiento = isEditing
        ? (mantenimiento!['ultimoMantenimiento'] as Timestamp).toDate()
        : DateTime.now();
    DateTime proximoMantenimiento = isEditing
        ? (mantenimiento!['proximoMantenimiento'] as Timestamp).toDate()
        : DateTime.now().add(const Duration(days: 30));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(15),
                  topRight: Radius.circular(15),
                ),
              ),
              child: Column(
                children: [
                  Container(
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
                          icon: const Icon(Icons.arrow_back,
                              color: Colors.white, size: 24),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 48.0),
                            child: Text(
                              isEditing
                                  ? 'Editar Mantenimiento'
                                  : 'Nuevo Mantenimiento',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Información del Mantenimiento',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  TextField(
                                    controller: tipoController,
                                    readOnly: true,
                                    decoration: InputDecoration(
                                      labelText: 'Tipo de Servicio',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                      prefixIcon: const Icon(Icons.build),
                                      suffixIcon: IconButton(
                                        icon: const Icon(Icons.arrow_drop_down),
                                        onPressed: () =>
                                            _mostrarSelectorTipoServicio(
                                                context, tipoController),
                                      ),
                                    ),
                                    onTap: () => _mostrarSelectorTipoServicio(
                                        context, tipoController),
                                  ),
                                  const SizedBox(height: 16),
                                  TextField(
                                    controller: descripcionController,
                                    maxLines: 3,
                                    decoration: InputDecoration(
                                      labelText: 'Descripción',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                      prefixIcon: const Icon(Icons.description),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Fechas',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  ListTile(
                                    leading: Icon(Icons.event_available,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary),
                                    title: const Text('Último Mantenimiento'),
                                    subtitle: Text(
                                      DateFormat('dd/MM/yyyy')
                                          .format(ultimoMantenimiento),
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.calendar_today),
                                      onPressed: () async {
                                        final fecha = await showDatePicker(
                                          context: context,
                                          initialDate: ultimoMantenimiento,
                                          firstDate: DateTime(2000),
                                          lastDate: DateTime.now(),
                                        );
                                        if (fecha != null) {
                                          setState(() =>
                                              ultimoMantenimiento = fecha);
                                        }
                                      },
                                    ),
                                  ),
                                  const Divider(),
                                  ListTile(
                                    leading: Icon(Icons.event,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary),
                                    title: const Text('Próximo Mantenimiento'),
                                    subtitle: Text(
                                      DateFormat('dd/MM/yyyy')
                                          .format(proximoMantenimiento),
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.calendar_today),
                                      onPressed: () async {
                                        final fecha = await showDatePicker(
                                          context: context,
                                          initialDate: proximoMantenimiento,
                                          firstDate: DateTime.now(),
                                          lastDate: DateTime(2100),
                                        );
                                        if (fecha != null) {
                                          setState(() =>
                                              proximoMantenimiento = fecha);
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: () async {
                              if (tipoController.text.isEmpty ||
                                  descripcionController.text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Por favor complete todos los campos')),
                                );
                                return;
                              }
                              try {
                                if (isEditing) {
                                  await mantenimientoDoc.reference.update({
                                    'tipo': tipoController.text,
                                    'descripcion': descripcionController.text,
                                    'ultimoMantenimiento':
                                        Timestamp.fromDate(ultimoMantenimiento),
                                    'proximoMantenimiento': Timestamp.fromDate(
                                        proximoMantenimiento),
                                  });
                                } else {
                                  await _agregarMantenimiento(
                                    tipo: tipoController.text,
                                    descripcion: descripcionController.text,
                                    ultimoMantenimiento: ultimoMantenimiento,
                                    proximoMantenimiento: proximoMantenimiento,
                                  );
                                }
                                if (context.mounted) {
                                  Navigator.pop(context);
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(isEditing
                                          ? 'Error al actualizar el mantenimiento'
                                          : 'Error al guardar el mantenimiento'),
                                    ),
                                  );
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Theme.of(context).colorScheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              isEditing ? 'Guardar Cambios' : 'Guardar',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showUpcomingMaintenance(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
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
            child: const Text(
              'Próximos Mantenimientos',
              style: TextStyle(color: Colors.white),
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: StreamBuilder<QuerySnapshot>(
              stream: db
                  .collection('cliente')
                  .doc(clientId)
                  .collection('bienes')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final bienes = snapshot.data!.docs;
                return FutureBuilder<List<Map<String, dynamic>>>(
                  future: Future.wait(bienes.map((doc) async {
                    final bien = doc.data() as Map<String, dynamic>;
                    final controlDoc = await doc.reference
                        .collection('mantenimiento')
                        .doc('control')
                        .get();

                    if (!controlDoc.exists) return {};

                    final control = controlDoc.data() ?? {};
                    final horasRestantes =
                        (control['proximoMantenimientoEn'] ?? 0) -
                            (control['horasServicio'] ?? 0);

                    return {
                      ...bien,
                      'horasRestantes': horasRestantes,
                    };
                  })),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final bienesConMantenimiento = snapshot.data!
                        .where((bien) => bien.isNotEmpty)
                        .where((bien) => bien['horasRestantes'] <= 100)
                        .toList();

                    return ListView.builder(
                      itemCount: bienesConMantenimiento.length,
                      itemBuilder: (context, index) {
                        final bien = bienesConMantenimiento[index];
                        return ListTile(
                          title: Text(bien['tipoBienNombre'] ?? 'Sin nombre'),
                          subtitle: Text(
                              'Horas restantes: ${bien['horasRestantes']}'),
                          leading: Icon(
                            Icons.warning,
                            color: bien['horasRestantes'] <= 100
                                ? Colors.red
                                : Colors.green,
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  void _showMaintenanceList(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(15),
              topRight: Radius.circular(15),
            ),
          ),
          child: Column(
            children: [
              // Encabezado
              Container(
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
                      icon: const Icon(Icons.arrow_back,
                          color: Colors.white, size: 24),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Programación de Mantenimiento',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                          softWrap: true,
                          overflow: TextOverflow.visible,
                          maxLines: 2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Contenido existente...
              Expanded(
                child: Stack(
                  children: [
                    StreamBuilder<QuerySnapshot>(
                      stream: db
                          .collection('cliente')
                          .doc(clientId)
                          .collection('bienes')
                          .doc(bien['uid'])
                          .collection('mantenimientos')
                          .orderBy('proximoMantenimiento', descending: false)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }

                        final mantenimientos = snapshot.data!.docs;

                        if (mantenimientos.isEmpty) {
                          return const Center(
                            child: Text('No hay mantenimientos programados'),
                          );
                        }

                        return ListView.builder(
                          itemCount: mantenimientos.length,
                          padding: const EdgeInsets.all(8),
                          itemBuilder: (context, index) {
                            final mantenimientoDoc = mantenimientos[index];
                            final mantenimiento =
                                mantenimientoDoc.data() as Map<String, dynamic>;
                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.symmetric(
                                  vertical: 4, horizontal: 2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                leading: const Icon(
                                  Icons.build_circle_outlined,
                                  size: 40,
                                ),
                                title: Text(
                                  mantenimiento['tipo'] ?? 'Sin tipo',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(
                                      mantenimiento['descripcion'] ??
                                          'Sin descripción',
                                      style: TextStyle(color: Colors.grey[600]),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(Icons.calendar_today,
                                            size: 16,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary),
                                        const SizedBox(width: 4),
                                        Text(
                                          DateFormat('dd/MM/yyyy').format(
                                            (mantenimiento[
                                                        'proximoMantenimiento']
                                                    as Timestamp)
                                                .toDate(),
                                          ),
                                          style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      onPressed: () =>
                                          _showMaintenanceFormModal(
                                        context,
                                        mantenimientoDoc: mantenimientoDoc,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      color:
                                          Theme.of(context).colorScheme.error,
                                      onPressed: () => _eliminarMantenimiento(
                                          context, mantenimientoDoc),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: FloatingActionButton(
                        heroTag: 'agregarMantenimiento',
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.add, color: Colors.white),
                            Text(
                              'Nuevo',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          _showMaintenanceFormModal(context);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _mostrarSelectorTipoServicio(
      BuildContext context, TextEditingController tipoController) {
    final searchController = TextEditingController();
    String searchQuery = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(15),
                  topRight: Radius.circular(15),
                ),
              ),
              child: Column(
                children: [
                  Container(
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
                        const Icon(Icons.build, color: Colors.white),
                        const SizedBox(width: 8),
                        const Text(
                          'Seleccionar Tipo de Servicio',
                          style: TextStyle(color: Colors.white, fontSize: 18),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextField(
                      controller: searchController,
                      decoration: const InputDecoration(
                        hintText: 'Buscar tipo de servicio...',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        setState(() {
                          searchQuery = value.toLowerCase();
                        });
                      },
                    ),
                  ),
                  Expanded(
                    child: FutureBuilder<List<Map<String, dynamic>>>(
                      future: ServicioFB().obtenerTiposServicioOrdenados(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }

                        final tiposServicio = snapshot.data!
                            .where((tipo) => tipo['nombre']
                                .toString()
                                .toLowerCase()
                                .contains(searchQuery))
                            .toList();

                        return ListView.builder(
                          itemCount: tiposServicio.length,
                          itemBuilder: (context, index) {
                            final tipo = tiposServicio[index];
                            return ListTile(
                              title: Text(tipo['nombre']),
                              onTap: () {
                                tipoController.text = tipo['nombre'];
                                Navigator.pop(context);
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _eliminarMantenimiento(
      BuildContext context, DocumentSnapshot mantenimientoDoc) async {
    final confirmacion = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.error,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(15),
                topRight: Radius.circular(15),
              ),
            ),
            child: const Text(
              'Eliminar Mantenimiento',
              style: TextStyle(color: Colors.white),
            ),
          ),
          content: const Text(
              '¿Está seguro de que desea eliminar este mantenimiento?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                'Eliminar',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ],
        );
      },
    );

    if (confirmacion == true) {
      try {
        await mantenimientoDoc.reference.delete();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Mantenimiento eliminado correctamente')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error al eliminar el mantenimiento')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 80,
        child: Material(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: () => _showMaintenanceList(context),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.build,
                    color: Colors.white,
                    size: 16,
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Mantenimiento',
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
    );
  }
}
