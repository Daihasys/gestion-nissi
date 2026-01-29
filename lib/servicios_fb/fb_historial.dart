import 'package:cloud_firestore/cloud_firestore.dart';

class HistorialFB {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Obtener los últimos recibos emitidos (por defecto)
  Future<List<DocumentSnapshot>> obtenerUltimosRecibosEmitidos() async {
    List<DocumentSnapshot> todosLosRecibos = [];

    // Obtener todos los clientes
    final clientesSnapshot = await _db.collection('cliente').get();

    // Por cada cliente, buscar sus facturas emitidas
    for (var cliente in clientesSnapshot.docs) {
      final facturasSnapshot = await cliente.reference
          .collection('factura')
          .where('facturado', isEqualTo: true)
          .orderBy('fechaEmision', descending: true)
          .get();

      todosLosRecibos.addAll(facturasSnapshot.docs);
    }

    // Ordenar por fecha de emisión
    todosLosRecibos.sort((a, b) {
      final fechaA =
          (a.data() as Map<String, dynamic>)['fechaEmision'] as Timestamp;
      final fechaB =
          (b.data() as Map<String, dynamic>)['fechaEmision'] as Timestamp;
      return fechaB.compareTo(fechaA);
    });

    return todosLosRecibos;
  }

  // Obtener documentos filtrados (recibos o presupuestos)
  Future<List<DocumentSnapshot>> obtenerDocumentosFiltrados({
    required String clienteId,
    required String tipoDocumento,
    required bool estado,
  }) async {
    final clienteRef = _db.collection('cliente').doc(clienteId);

    if (tipoDocumento == 'Recibo') {
      // Buscar en colección de facturas
      final querySnapshot = await clienteRef
          .collection('factura')
          .where('facturado', isEqualTo: estado)
          .orderBy('fechaEmision', descending: true)
          .get();
      return querySnapshot.docs;
    } else {
      // Buscar en colección de presupuestos
      final querySnapshot = await clienteRef
          .collection('presupuesto')
          .where('aprovacion', isEqualTo: estado)
          .orderBy('fechaCreacion', descending: true)
          .get();
      return querySnapshot.docs;
    }
  }

  // Cargar todos los clientes
  Future<List<DocumentSnapshot>> cargarTodosLosClientes() async {
    final querySnapshot = await _db.collection('cliente').get();
    return querySnapshot.docs;
  }

  // Obtener nombre del cliente
  Future<String> obtenerNombreCliente(String clienteId) async {
    final docSnapshot = await _db.collection('cliente').doc(clienteId).get();
    return docSnapshot.data()?['name'] ?? 'Cliente no encontrado';
  }

  // Agregar esta nueva función
  Future<Map<String, dynamic>?> obtenerDatosBien(
      String clienteId, String bienId) async {
    try {
      if (clienteId.isEmpty || bienId.isEmpty) return null;

      final docSnapshot = await _db
          .collection('cliente')
          .doc(clienteId)
          .collection('bienes')
          .doc(bienId)
          .get();

      if (!docSnapshot.exists) return null;

      return docSnapshot.data();
    } catch (e) {
      print('Error al obtener datos del bien: $e');
      return null;
    }
  }
}
