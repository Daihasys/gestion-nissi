import 'package:cloud_firestore/cloud_firestore.dart';

class FbAuditoria {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late final CollectionReference _auditoriaCollection;

  FbAuditoria() {
    _auditoriaCollection = _firestore.collection('auditoria');
  }

  /// Agrega un nuevo registro de auditoría a la base de datos.
  ///
  /// [userId] - El ID del usuario que realiza la acción.
  /// [userName] - El nombre del usuario.
  /// [action] - La acción realizada (ej: 'CREAR', 'MODIFICAR').
  /// [module] - El módulo afectado (ej: 'CLIENTES', 'BIENES').
  /// [details] - Un mapa opcional con detalles adicionales sobre el evento.
  Future<void> addAuditLog({
    required String userId,
    required String userName,
    required String action,
    required String module,
    Map<String, dynamic>? details,
  }) async {
    try {
      await _auditoriaCollection.add({
        'userId': userId,
        'userName': userName,
        'action': action,
        'module': module,
        'details': details ?? {},
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error al agregar el registro de auditoría: $e');
      // Considera un manejo de errores más robusto para producción.
    }
  }

  /// Obtiene un stream de los registros de auditoría, ordenados por fecha descendente.
  ///
  /// [limit] - El número máximo de registros a obtener.
  Stream<QuerySnapshot> getAuditLogs({int limit = 50}) {
    return _auditoriaCollection
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots();
  }

  /// Obtiene lotes adicionales de registros para paginación (scroll infinito).
  ///
  /// [startAfter] - El snapshot del último documento visto para iniciar la nueva búsqueda.
  /// [limit] - El número máximo de registros a obtener.
  Future<QuerySnapshot> getMoreAuditLogs(DocumentSnapshot startAfter, {int limit = 50}) {
    return _auditoriaCollection
        .orderBy('timestamp', descending: true)
        .startAfterDocument(startAfter)
        .limit(limit)
        .get();
  }
}
