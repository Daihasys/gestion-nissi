import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:servicios_nissi/servicios_fb/fb_auditoria.dart';

final FbAuditoria _auditoriaService = FbAuditoria();

class BudgetService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<QuerySnapshot> getClientes() {
    return _firestore.collection('cliente').get();
  }

  Future<QuerySnapshot> getTipoServicios() {
    return _firestore.collection('tipo_servicio').get();
  }

  Future<List<DocumentSnapshot>> getBienes(String clientId) async {
    var bienesSnapshot = await _firestore
        .collection('cliente')
        .doc(clientId)
        .collection('bienes')
        .get();
    return bienesSnapshot.docs;
  }

  Future<DocumentSnapshot> getTipoBien(String tipoBienId) {
    return _firestore.collection('tipo_bien').doc(tipoBienId).get();
  }

  Future<void> savePresupuesto(
      String clientId, Map<String, dynamic> presupuesto, {required String currentUserId, required String currentUserName}) async {
    try {
      DocumentReference docRef = await _firestore
          .collection('cliente')
          .doc(clientId)
          .collection('presupuesto')
          .add(presupuesto);

      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'CREAR',
        module: 'PRESUPUESTOS',
        details: {
          'clienteId': clientId,
          'presupuestoId': docRef.id,
          'total': presupuesto['total'],
        },
      );

    } catch (e) {
      throw Exception('Error al guardar el presupuesto: $e');
    }
  }

  Future<Map<String, dynamic>> getPresupuesto(String presupuestoId) async {
    try {
      DocumentSnapshot snapshot = await FirebaseFirestore.instance
          .collection('Presupuestos')
          .doc(presupuestoId)
          .get();

      if (snapshot.exists) {
        return snapshot.data() as Map<String, dynamic>;
      } else {
        throw Exception('Presupuesto no encontrado');
      }
    } catch (e) {
      throw Exception('Error al obtener el presupuesto: $e');
    }
  }

  Future<void> saveFactura(String clientId, String presupuestoId,
      Map<String, dynamic> factura) async {
    try {
      // Primero, actualizar el presupuesto existente
      await _firestore
          .collection('cliente')
          .doc(clientId)
          .collection('presupuesto')
          .doc(presupuestoId)
          .update({
        'facturado': true,
        'fechaFacturacion': DateTime.now(),
        'iva': factura['iva'],
        'igtf': factura['igtf'],
        'total': factura['total'],
      });

      // Luego, crear un nuevo documento en la colección de facturas
      await _firestore
          .collection('cliente')
          .doc(clientId)
          .collection('facturas')
          .add({
        ...factura,
        'presupuestoId': presupuestoId,
        'fechaEmision': DateTime.now(),
        'estado': 'emitida',
      });
    } catch (e) {
      throw Exception('Error al guardar la factura: $e');
    }
  }

  Future<void> updatePresupuestoWithFactura(
      String presupuestoId, Map<String, dynamic> facturaData, {required String currentUserId, required String currentUserName}) async {
    try {
      // Aseguramos que el clientId existe
      if (facturaData['clienteId'] == null) {
        throw Exception('clienteId es requerido');
      }

      // 1. Actualizamos el presupuesto
      await _firestore
          .collection('cliente')
          .doc(facturaData['clienteId'])
          .collection('presupuesto')
          .doc(presupuestoId)
          .update({
        'facturado': true,
        'fechaFacturacion': Timestamp.now(),
      });

      // 2. Creamos la factura
      Map<String, dynamic> datosFactura = {
        ...facturaData,
        'fechaEmision': Timestamp.now(),
        'facturado': true,
        'presupuestoId': presupuestoId,
      };

      await _firestore
          .collection('cliente')
          .doc(facturaData['clienteId'])
          .collection('factura')
          .doc(presupuestoId)
          .set(datosFactura, SetOptions(merge: true));

      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'FACTURAR',
        module: 'PRESUPUESTOS',
        details: {
          'clienteId': facturaData['clienteId'],
          'presupuestoId': presupuestoId,
          'totalFactura': facturaData['total'],
        },
      );

    } catch (e) {
      throw Exception('Error al procesar la factura: $e');
    }
  }

  Future<void> updatePresupuestoStatus(String presupuestoId, String clientId,
      Map<String, dynamic> status, {required String currentUserId, required String currentUserName}) async {
    try {
      await _firestore
          .collection('cliente')
          .doc(clientId)
          .collection('presupuesto')
          .doc(presupuestoId)
          .update(status);

      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'MODIFICAR_ESTADO',
        module: 'PRESUPUESTOS',
        details: {
          'clienteId': clientId,
          'presupuestoId': presupuestoId,
          'nuevoEstado': status,
        },
      );

    } catch (e) {
      throw Exception('Error al actualizar estado del presupuesto: $e');
    }
  }

  Future<List<DocumentSnapshot>> getPresupuestosPendientes() async {
    try {
      var snapshot = await _firestore
          .collectionGroup('presupuesto')
          .orderBy('fechaCreacion', descending: true)
          .get();

      // Filtrar los presupuestos que no tienen ninguno de los tres campos
      var presupuestosPendientes = snapshot.docs.where((doc) {
        var data = doc.data();
        bool noTieneAprovacion = !data.containsKey('aprovacion');
        bool noTieneTerminado = !data.containsKey('terminado');
        bool noTieneFacturado = !data.containsKey('facturado');
        return noTieneAprovacion && noTieneTerminado && noTieneFacturado;
      }).toList();

      return presupuestosPendientes;
    } catch (e) {
      throw Exception('Error al obtener presupuestos pendientes: $e');
    }
  }

  Future<void> updateAprovacion(
      DocumentReference presupuestoRef, bool aprovacion, {required String currentUserId, required String currentUserName}) async {
    try {
      Map<String, dynamic> updateData = {
        'aprovacion': aprovacion,
        'fechaAprovacion': Timestamp.now(),
        'estado': aprovacion ? 'aprobado' : 'rechazado',
      };

      await presupuestoRef.update(updateData);

      final presupuestoDoc = await presupuestoRef.get();
      final clienteRef = presupuestoDoc.reference.parent.parent;

      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'APROBACION',
        module: 'PRESUPUESTOS',
        details: {
          'clienteId': clienteRef?.id ?? 'desconocido',
          'presupuestoId': presupuestoRef.id,
          'aprobado': aprovacion,
        },
      );

    } catch (e) {
      throw Exception('Error al actualizar el estado de aprobación: $e');
    }
  }

  Future<void> borrarPresupuesto(String clientId, String presupuestoId, {required String currentUserId, required String currentUserName}) async {
    try {
      final docRef = _firestore.collection('cliente').doc(clientId).collection('presupuesto').doc(presupuestoId);
      final doc = await docRef.get();
      final data = doc.data();

      await docRef.delete();

      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'ELIMINAR',
        module: 'PRESUPUESTOS',
        details: {
          'clienteId': clientId,
          'presupuestoId': presupuestoId,
          'datosEliminados': data ?? {},
        },
      );

    } catch (e) {
      throw Exception('Error al borrar el presupuesto: $e');
    }
  }

  Future<void> updatePresupuesto(String clientId, String presupuestoId, Map<String, dynamic> presupuesto, {required String currentUserId, required String currentUserName}) async {
    try {
      await _firestore
          .collection('cliente')
          .doc(clientId)
          .collection('presupuesto')
          .doc(presupuestoId)
          .update(presupuesto);

      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'MODIFICAR',
        module: 'PRESUPUESTOS',
        details: {
          'clienteId': clientId,
          'presupuestoId': presupuestoId,
          'datosActualizados': presupuesto,
        },
      );

    } catch (e) {
      throw Exception('Error al actualizar el presupuesto: $e');
    }
  }

  Future<void> addAuditLog({
    required String userId,
    required String userName,
    required String action,
    required String module,
    required Map<String, dynamic> details,
  }) async {
    await _auditoriaService.addAuditLog(
      userId: userId,
      userName: userName,
      action: action,
      module: module,
      details: details,
    );
  }
}
