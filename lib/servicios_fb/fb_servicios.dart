import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:servicios_nissi/servicios_fb/fb_auditoria.dart';

final FbAuditoria _auditoriaService = FbAuditoria();

class ServicioFB {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<Map<String, String?>> obtenerLocalidadYDireccion(
      String clienteId, String bienId) async {
    try {
      DocumentSnapshot bienSnapshot = await _firestore
          .collection('cliente')
          .doc(clienteId)
          .collection('bienes')
          .doc(bienId)
          .get();

      if (bienSnapshot.exists) {
        Map<String, dynamic> bienData =
            bienSnapshot.data() as Map<String, dynamic>;
        return {
          'localidad': bienData['localidad'] as String? ?? 'No disponible',
          'direccion': bienData['direccion'] as String? ?? 'No disponible'
        };
      } else {
        return {'localidad': 'No disponible', 'direccion': 'No disponible'};
      }
    } catch (e) {
      throw Exception('Error al obtener los datos del bien: $e');
    }
  }

  Future<List<Map<String, dynamic>>> mostrarTiposServicio() async {
    try {
      QuerySnapshot queryTiposServicio =
          await _firestore.collection("tipo_servicio").get();
      return queryTiposServicio.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          "nombre": data['nombre'],
          "uid": doc.id,
          "createdAt": data['createdAt'] ?? Timestamp.now(),
        };
      }).toList();
    } catch (e) {
      throw Exception('Error al obtener tipos de servicio: $e');
    }
  }

  Future<void> updateTipoServicio(Map<String, dynamic> tipoServicio, {required String currentUserId, required String currentUserName}) async {
    try {
      await _firestore
          .collection('tipo_servicio')
          .doc(tipoServicio['uid'])
          .update({
        'nombre': tipoServicio['nombre'],
      });

      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'MODIFICAR',
        module: 'TIPOS_SERVICIO',
        details: {
          'tipoServicioId': tipoServicio['uid'],
          'nuevoNombre': tipoServicio['nombre'],
        },
      );

    } catch (e) {
      throw Exception('Error al actualizar tipo de servicio: $e');
    }
  }

  Future<void> borrarTipoServicio(String uid, {required String currentUserId, required String currentUserName}) async {
    try {
      final doc = await _firestore.collection('tipo_servicio').doc(uid).get();
      final data = doc.data();

      await _firestore.collection('tipo_servicio').doc(uid).delete();

      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'ELIMINAR',
        module: 'TIPOS_SERVICIO',
        details: {
          'tipoServicioId': uid,
          'datosEliminados': data ?? {},
        },
      );

    } catch (e) {
      throw Exception('Error al eliminar tipo de servicio: $e');
    }
  }

  Future<void> agregarTipoServicio(Map<String, dynamic> tipoServicio, {required String currentUserId, required String currentUserName}) async {
    try {
      DocumentReference docRef = await _firestore.collection('tipo_servicio').add({
        'nombre': tipoServicio['nombre'],
        'createdAt': Timestamp.now(),
      });

      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'CREAR',
        module: 'TIPOS_SERVICIO',
        details: {
          'tipoServicioId': docRef.id,
          'nombre': tipoServicio['nombre'],
        },
      );

    } catch (e) {
      throw Exception('Error al agregar tipo de servicio: $e');
    }
  }

  Future<List<DocumentSnapshot>> cargarPresupuestosActivos() async {
    try {
      var snapshot = await _firestore.collectionGroup('presupuesto').get();
      return snapshot.docs
          .where((doc) =>
              doc.data().containsKey('aprovacion') &&
              doc.data()['aprovacion'] == true &&
              (doc.data()['terminado'] == null ||
                  !doc.data().containsKey('terminado')))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> actualizarAprovacion(
      DocumentReference presupuestoRef, bool aprovacion) async {
    try {
      await presupuestoRef.update({'aprovacion': aprovacion});
    } catch (e) {
      throw Exception('Error al actualizar la aprobación');
    }
  }

  Future<void> actualizarTerminado(
      DocumentReference presupuestoRef, bool terminado) async {
    try {
      await presupuestoRef.update({'terminado': terminado});
    } catch (e) {
      throw Exception('Error al actualizar el estado del servicio');
    }
  }

  Future<int> obtenerNivelUsuario(String uid) async {
    try {
      final userDoc = await _firestore.collection('usuarios').doc(uid).get();
      return userDoc.data()?['nivel'] ?? 1;
    } catch (e) {
      return 1;
    }
  }

  Future<DocumentSnapshot?> obtenerDatosCliente(
      DocumentReference? clienteRef) async {
    if (clienteRef == null) return null;
    try {
      return await clienteRef.get();
    } catch (e) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> obtenerTiposServicioOrdenados() async {
    try {
      QuerySnapshot queryTiposServicio =
          await _firestore.collection("tipo_servicio").orderBy('nombre').get();
      return queryTiposServicio.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          "nombre": data['nombre'],
          "uid": doc.id,
          "createdAt": data['createdAt'] ?? Timestamp.now(),
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }
}
