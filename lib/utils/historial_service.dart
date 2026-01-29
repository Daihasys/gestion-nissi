import 'package:cloud_firestore/cloud_firestore.dart';

class HistorialService {
  final String id;
  final String clienteId;
  final DateTime fecha;
  final double total;
  final bool estado;
  final String tipoDocumento;
  final String moneda;
  final double subtotal;
  final double iva;
  final double igtf;

  HistorialService({
    required this.id,
    required this.clienteId,
    required this.fecha,
    required this.total,
    required this.estado,
    required this.tipoDocumento,
    required this.moneda,
    required this.subtotal,
    required this.iva,
    required this.igtf,
  });

  factory HistorialService.fromSnapshot(DocumentSnapshot doc, String tipo) {
    final data = doc.data() as Map<String, dynamic>;

    // Manejar la fecha según el tipo de documento
    final Timestamp timestamp = tipo == 'Recibo'
        ? data['fechaEmision'] ?? Timestamp.now()
        : data['fechaCreacion'] ?? Timestamp.now();

    // Manejar el estado según el tipo de documento
    final bool estado = tipo == 'Recibo'
        ? data['facturado'] ?? false
        : data['aprovacion'] ?? false;

    return HistorialService(
      id: doc.id,
      clienteId: data['clienteId'] ?? '',
      fecha: timestamp.toDate(),
      total: (data['total'] ?? 0.0).toDouble(),
      estado: estado,
      tipoDocumento: tipo,
      moneda: data['moneda'] ?? 'Dólares',
      subtotal: (data['subtotal'] ?? 0.0).toDouble(),
      iva: (data['iva'] ?? 0.0).toDouble(),
      igtf: (data['igtf'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'clienteId': clienteId,
      'fecha': Timestamp.fromDate(fecha),
      'total': total,
      'estado': estado,
      'tipoDocumento': tipoDocumento,
      'moneda': moneda,
      'subtotal': subtotal,
      'iva': iva,
      'igtf': igtf,
    };
  }
}
