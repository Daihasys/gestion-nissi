import 'package:flutter/material.dart';
import '../../utils/service_model.dart';

Widget buildNuevoServiceList(
    List<Service> selectedServices,
    String? selectedCurrency,
    Function(String uniqueId) onRemove,
    Future<Map<String, dynamic>?> Function(String bienId) obtenerDatosDelBien) {
  final currencySymbol = selectedCurrency == 'Bolívares'
      ? 'Bs.'
      : selectedCurrency == 'Dólares'
          ? '\$'
          : '';

  return ListView.builder(
    itemCount: selectedServices.length,
    itemBuilder: (context, index) {
      final service = selectedServices[index];

      return FutureBuilder<Map<String, dynamic>?>(
        future: service.bienId != null
            ? obtenerDatosDelBien(service.bienId!)
            : Future.value(null), // Maneja el caso nulo
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return CircularProgressIndicator(); // Muestra un indicador de carga mientras se obtiene la información
          } else if (snapshot.hasError) {
            return Text('Error al obtener los datos del bien');
          } else {
            final bienData = snapshot.data;
            final localidad = bienData?['localidad'] ?? 'No disponible';
            final direccion = bienData?['direccion'] ?? 'No disponible';

            return Container(
              margin:
                  const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.5),
                    spreadRadius: 2,
                    blurRadius: 5,
                    offset: Offset(0, 3), // Cambia la posición de la sombra
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(service.name,
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Row(
                    children: [
                      Spacer(),
                      Text(
                        service.serial,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  Text('Servicio: ${service.serviceName}'),
                  Text('Descripción: ${service.description}'),
                  Text('Localidad: $localidad'),
                  Text('Dirección: $direccion'),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                          'Precio: $currencySymbol${service.price.toStringAsFixed(2)}'),
                    ],
                  ),
                ],
              ),
            );
          }
        },
      );
    },
  );
}
