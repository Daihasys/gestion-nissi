import 'package:cloud_firestore/cloud_firestore.dart';

class FbErrorLogs {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late final CollectionReference _errorLogsCollection;

  FbErrorLogs() {
    _errorLogsCollection = _firestore.collection('error_logs');
  }

  /// Registra un nuevo error en la base de datos.
  Future<void> logError({
    String? userId,
    String? userName,
    required String errorType,
    required String errorMessage,
    String? stackTrace,
    String? context,
  }) async {
    try {
      await _errorLogsCollection.add({
        'timestamp': FieldValue.serverTimestamp(),
        'userId': userId,
        'userName': userName,
        'errorType': errorType,
        'errorMessage': errorMessage,
        'stackTrace': stackTrace,
        'context': context,
      });
    } catch (e) {
      // Si falla el registro del error, al menos imprimirlo en consola.
      print('Error al registrar el log de errores: $e');
    }
  }

  /// Obtiene un stream de los registros de errores, ordenados por fecha descendente.
  Stream<QuerySnapshot> getErrorLogs({int limit = 50}) {
    return _errorLogsCollection
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots();
  }
}