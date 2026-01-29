import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../utils/historial_informes_pdf_generator.dart';

class HistorialInformesPage extends StatefulWidget {
  final String bienId;
  final String clienteId;

  const HistorialInformesPage({
    super.key,
    required this.bienId,
    required this.clienteId,
  });

  @override
  _HistorialInformesPageState createState() => _HistorialInformesPageState();
}

class _HistorialInformesPageState extends State<HistorialInformesPage> {
  DateTimeRange? selectedDateRange;

  // Método para seleccionar una fecha individual
  Future<void> _seleccionarFecha(bool esInicial) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: esInicial
          ? selectedDateRange?.start ?? DateTime.now()
          : selectedDateRange?.end ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: Theme.of(context).colorScheme.primary,
                  onPrimary: Colors.white,
                ),
            iconTheme: IconThemeData(
              color: Theme.of(context).colorScheme.primary,
            ),
            // Personalizar los iconos del selector
            iconButtonTheme: IconButtonThemeData(
              style: ButtonStyle(
                iconSize: WidgetStateProperty.all(24.0),
              ),
            ),
          ),
          child: Container(
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                alwaysUse24HourFormat: true,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 400,
                      maxHeight: 600,
                    ),
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        iconTheme: IconThemeData(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        // Personalizar los iconos de navegación
                        navigationRailTheme: NavigationRailThemeData(
                          selectedIconTheme: IconThemeData(
                            color: Theme.of(context).colorScheme.primary,
                            size: 24,
                          ),
                          unselectedIconTheme: IconThemeData(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withOpacity(0.5),
                            size: 24,
                          ),
                        ),
                      ),
                      child: child!,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      // Personalizar los iconos de los botones de navegación
      keyboardType: TextInputType.none,
      // Cambiar el texto de los botones
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      helpText:
          esInicial ? 'Seleccionar fecha inicial' : 'Seleccionar fecha final',
      errorFormatText: 'Formato de fecha inválido',
      errorInvalidText: 'Fecha inválida',
      fieldHintText: 'dd/mm/aaaa',
      fieldLabelText: 'Ingrese la fecha',
    );

    if (picked != null) {
      setState(() {
        if (esInicial) {
          selectedDateRange = DateTimeRange(
            start: picked,
            end: selectedDateRange?.end ?? DateTime.now(),
          );
        } else {
          selectedDateRange = DateTimeRange(
            start: selectedDateRange?.start ?? picked,
            end: picked,
          );
        }
      });

      // Solo aplicar filtros si ambas fechas están seleccionadas
      if (selectedDateRange?.start != null && selectedDateRange?.end != null) {
        // Validar que la fecha inicial no sea posterior a la final
        if (selectedDateRange!.start.isAfter(selectedDateRange!.end)) {
          setState(() {
            selectedDateRange = DateTimeRange(
              start: selectedDateRange!.end,
              end: selectedDateRange!.start,
            );
          });
        }
      }
    }
  }

  // Método para filtrar informes por rango de fechas
  bool _filtrarPorFecha(DocumentSnapshot informe) {
    if (selectedDateRange == null) return true;

    final DateTime fechaInforme = (informe['fechaServicio'] ?? informe['fechaCreacion']).toDate();
    
    return fechaInforme.isAtSameMomentAs(selectedDateRange!.start) ||
           fechaInforme.isAtSameMomentAs(selectedDateRange!.end) ||
           (fechaInforme.isAfter(selectedDateRange!.start) && 
            fechaInforme.isBefore(selectedDateRange!.end));
  }

  // Modificar el widget de la barra de filtros
  Widget _buildFiltroFechas() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(
          bottom: BorderSide(
            color: Colors.grey[300]!,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Campo de fecha inicial
          Expanded(
            child: InkWell(
              onTap: () => _seleccionarFecha(true),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.5),
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        selectedDateRange?.start != null
                            ? DateFormat('dd/MM/yyyy')
                                .format(selectedDateRange!.start)
                            : 'Fecha inicial',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Separador
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Icon(
              Icons.arrow_forward,
              color: Theme.of(context).colorScheme.primary,
              size: 20,
            ),
          ),
          // Campo de fecha final
          Expanded(
            child: InkWell(
              onTap: () => _seleccionarFecha(false),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.5),
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        selectedDateRange?.end != null
                            ? DateFormat('dd/MM/yyyy')
                                .format(selectedDateRange!.end)
                            : 'Fecha final',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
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
            Flexible(
              child: Text(
                'Historial del Bien',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 24.0,
                ),
                overflow: TextOverflow.visible,
                softWrap: true,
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
          // Barra de filtro de fechas
          _buildFiltroFechas(),
          // Lista de informes
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('informes')
                  .where('bienId', isEqualTo: widget.bienId)
                  .orderBy('fechaCreacion', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Error: ${snapshot.error}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData) {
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
                              Icons.history,
                              size: 30,
                              color: Theme.of(context).primaryColor,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Cargando historial...',
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Filtrar informes por rango de fechas
                final informes = snapshot.data!.docs
                    .where(_filtrarPorFecha)
                    .toList();

                if (informes.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.history_outlined,
                          size: 48,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No hay informes disponibles',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: informes.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final informe = informes[index].data() as Map<String, dynamic>;
                    return Card(
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ExpansionTile(
                        leading: Icon(
                          Icons.build_circle,
                          color: Theme.of(context).colorScheme.primary,
                          size: 32,
                        ),
                        title: Text(
                          informe['tipoServicio'],
                          style: const TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat('dd/MM/yyyy HH:mm').format(
                                (informe['fechaServicio'] ?? informe['fechaCreacion'])
                                    .toDate(),
                              ),
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                            if (informe['presupuestoId'] != null) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.receipt_long,
                                    size: 16,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Presupuesto #${informe['presupuestoId']}',
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.primary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Descripción:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(informe['descripcion']),
                                if ((informe['imagenes'] as List).isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  Text(
                                    'Imágenes:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  GridView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      crossAxisSpacing: 8,
                                      mainAxisSpacing: 8,
                                    ),
                                    itemCount: (informe['imagenes'] as List).length,
                                    itemBuilder: (context, imageIndex) {
                                      return InkWell(
                                        onTap: () => _showFullImage(
                                          context,
                                          informe['imagenes'][imageIndex],
                                        ),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                                  .withOpacity(0.3),
                                            ),
                                          ),
                                          clipBehavior: Clip.antiAlias,
                                          child: Image.network(
                                            informe['imagenes'][imageIndex],
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'generarPDF',
        backgroundColor: Theme.of(context).colorScheme.primary,
        onPressed: () async {
          try {
            final bienDoc = await FirebaseFirestore.instance
                .collection('cliente')
                .doc(widget.clienteId)
                .collection('bienes')
                .doc(widget.bienId)
                .get();

            if (!bienDoc.exists) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No se encontró información del bien'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }

            final bienData = bienDoc.data() as Map<String, dynamic>;

            if (bienData['tipoBienNombre'] == null ||
                bienData['serial'] == null ||
                bienData['descripcion'] == null ||
                bienData['localidad'] == null) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Faltan datos necesarios del bien'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }

            // Obtener informes del snapshot actual (ya filtrados por fecha)
            final informesSnapshot = await FirebaseFirestore.instance
                .collection('informes')
                .where('bienId', isEqualTo: widget.bienId)
                .orderBy('fechaCreacion', descending: true)
                .get();

            // Filtrar los informes del snapshot según el rango de fechas actual
            final informesFiltrados = informesSnapshot.docs.where((doc) {
              if (selectedDateRange == null) return true;

              final DateTime fechaInforme = (doc['fechaServicio'] ?? doc['fechaCreacion']).toDate();
              
              return fechaInforme.isAtSameMomentAs(selectedDateRange!.start) ||
                     fechaInforme.isAtSameMomentAs(selectedDateRange!.end) ||
                     (fechaInforme.isAfter(selectedDateRange!.start) && 
                      fechaInforme.isBefore(selectedDateRange!.end));
            }).toList();

            if (!context.mounted) return;

            if (informesFiltrados.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No hay informes para generar el PDF'),
                  backgroundColor: Colors.orange,
                ),
              );
              return;
            }

            final tipoBien = bienData['tipoBienNombre'] ?? 'Bien';

            await HistorialInformesPdfGenerator.generateAndSharePDF(
              context: context,
              informes: informesFiltrados,
              bienData: bienData,
              titulo: 'Historial de $tipoBien',
              tipo: 'Informe',
            );
          } catch (e) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error al generar el PDF: ${e.toString()}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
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
    );
  }

  void _showFullImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          children: [
            Image.network(imageUrl),
            Positioned(
              right: 8,
              top: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
