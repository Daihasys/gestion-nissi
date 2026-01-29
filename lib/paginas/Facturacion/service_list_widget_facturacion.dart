import 'package:flutter/material.dart';
import '../../../utils/factura_service_model.dart';

Widget buildServiceList(List<FacturaService> selectedServices,
    String? selectedCurrency, Function(String uniqueId) onRemove) {
  final currencySymbol = selectedCurrency == 'Bolívares'
      ? 'Bs.'
      : selectedCurrency == 'Dólares'
          ? '\$'
          : '';

  return ListView.builder(
    itemCount: selectedServices.length,
    itemBuilder: (context, index) {
      final service = selectedServices[index];
      final iva = service.price * 0.16;
      final igtf = selectedCurrency == 'Dólares' ? service.price * 0.03 : 0.0;
      final total = service.price + iva + igtf;

      return Container(
        margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10.0),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.5),
              spreadRadius: 2,
              blurRadius: 5,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(service.name, style: TextStyle(fontWeight: FontWeight.bold)),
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
            Text('Localidad: ${service.localidad ?? 'No disponible'}'),
            Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                    'Precio: $currencySymbol${service.price.toStringAsFixed(2)}'),
                Text('IVA (16%): $currencySymbol${iva.toStringAsFixed(2)}'),
              ],
            ),
            if (selectedCurrency == 'Dólares')
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('IGTF (3%): $currencySymbol${igtf.toStringAsFixed(2)}'),
                  Text('Total: $currencySymbol${total.toStringAsFixed(2)}',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
          ],
        ),
      );
    },
  );
}
