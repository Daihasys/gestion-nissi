import 'package:flutter/material.dart';
import '../../utils/service_model.dart';
import 'informe_form.dart';
import 'historial_informes_page.dart';

Widget buildNuevoServiceList(
    List<Service> selectedServices,
    String? selectedCurrency,
    Function(String uniqueId) onRemove,
    Future<Map<String, dynamic>?> Function(String bienId) obtenerDatosDelBien,
    [int userLevel = 1]) {
  final currencySymbol = selectedCurrency == 'Bolívares'
      ? 'Bs.'
      : selectedCurrency == 'Dólares'
          ? '\$'
          : '';

  return ListView.builder(
    itemCount: selectedServices.length,
    padding: const EdgeInsets.all(16),
    itemBuilder: (context, index) {
      final service = selectedServices[index];

      return FutureBuilder<Map<String, dynamic>?>(
        future: service.bienId != null
            ? obtenerDatosDelBien(service.bienId!)
            : Future.value(null),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: CircularProgressIndicator(),
              ),
            );
          }

          final bienData = snapshot.data;
          final localidad = bienData?['localidad'] ?? 'No disponible';
          final direccion = bienData?['direccion'] ?? 'No disponible';

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Encabezado con nombre y precio
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.05),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    children: [
                      // Icono
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.computer,
                          color: Theme.of(context).colorScheme.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Nombre y serial/descripción
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service.serviceName == 'Extra'
                                  ? 'Extra'
                                  : service.name,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (service.serviceName != 'Extra')
                              Text(
                                'Serial: ${service.serial}',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Precio
                      if (userLevel > 1)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$currencySymbol${service.price.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.green[700],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Detalles
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      if (service.serviceName != 'Extra') ...[
                        _buildDetailRow(
                          context,
                          'Servicio',
                          service.serviceName,
                          Icons.build_outlined,
                        ),
                        if (service.description.isNotEmpty)
                          _buildDetailRow(
                            context,
                            'Descripción',
                            service.description,
                            Icons.description_outlined,
                          ),
                        _buildDetailRow(
                          context,
                          'Localidad',
                          localidad,
                          Icons.location_on_outlined,
                        ),
                        _buildDetailRow(
                          context,
                          'Dirección',
                          direccion,
                          Icons.home_outlined,
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildInformeButton(
                                context,
                                'Ver Historial',
                                Icons.history,
                                () => _showHistorialInformes(context,
                                    service.bienId!, service.clientId ?? ''),
                              ),
                              _buildInformeButton(
                                context,
                                'Crear Informe',
                                Icons.note_add,
                                () => _showCrearInformeModal(context, service),
                              ),
                            ],
                          ),
                        ),
                      ] else
                        _buildDetailRow(
                          context,
                          'Descripción',
                          service.name,
                          Icons.description_outlined,
                        ),
                    ],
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

Widget _buildDetailRow(
    BuildContext context, String label, String value, IconData icon) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _buildInformeButton(
    BuildContext context, String label, IconData icon, VoidCallback onPressed) {
  return ElevatedButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 16),
    label: Text(
      label,
      style: const TextStyle(fontSize: 12),
    ),
    style: ElevatedButton.styleFrom(
      backgroundColor: Theme.of(context).colorScheme.primary,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      minimumSize: const Size(100, 30),
    ),
  );
}

void _showCrearInformeModal(BuildContext context, Service service) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => InformeForm(
      service: service,
      onInformeCreated: () {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Informe creado exitosamente')),
        );
      },
      clientId: service.clientId ?? '',
    ),
  );
}

void _showHistorialInformes(
    BuildContext context, String bienId, String clienteId) {
  print('Navegando a historial con bienId: $bienId y clienteId: $clienteId');
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => HistorialInformesPage(
        bienId: bienId,
        clienteId: clienteId,
      ),
    ),
  );
}
