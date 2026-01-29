import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:servicios_nissi/servicios_fb/fb_auditoria.dart';
import 'package:flutter/material.dart';

FirebaseFirestore db = FirebaseFirestore.instance;
final FbAuditoria _auditoriaService = FbAuditoria();

Future<void> actualizarUsuario(String uid, Map<String, dynamic> data,
    {required String currentUserId, required String currentUserName}) async {
  try {
    await db.collection('usuarios').doc(uid).update(data);

    await _auditoriaService.addAuditLog(
      userId: currentUserId,
      userName: currentUserName,
      action: 'MODIFICAR',
      module: 'USUARIOS',
      details: {
        'usuarioId': uid,
        'datosActualizados': data,
      },
    );
  } catch (e) {
    debugPrint('Error al actualizar usuario: $e');
    throw Exception('Error al actualizar usuario: $e');
  }
}

// Añadir función para obtener descripción del nivel
String obtenerDescripcionNivel(int nivel) {
  switch (nivel) {
    case 1:
      return 'Nivel 1 - Básico';
    case 2:
      return 'Nivel 2 - Intermedio';
    case 3:
      return 'Nivel 3 - Administrador';
    default:
      return 'Nivel 1 - Básico';
  }
}

Future<void> borrarUsuario(String uid,
    {required String currentUserId, required String currentUserName}) async {
  try {
    final doc = await db.collection('usuarios').doc(uid).get();
    final data = doc.data();

    await db.collection('usuarios').doc(uid).delete();

    await _auditoriaService.addAuditLog(
      userId: currentUserId,
      userName: currentUserName,
      action: 'ELIMINAR',
      module: 'USUARIOS',
      details: {
        'usuarioId': uid,
        'datosEliminados': data ?? {},
      },
    );
  } catch (e) {
    debugPrint('Error al borrar usuario: $e');
    throw Exception('Error al borrar usuario: $e');
  }
}

Future<void> aprobarUsuario(String uid,
    {required String currentUserId, required String currentUserName}) async {
  try {
    await db.collection('usuarios').doc(uid).update({'aprobado': true});

    await _auditoriaService.addAuditLog(
      userId: currentUserId,
      userName: currentUserName,
      action: 'APROBAR',
      module: 'USUARIOS',
      details: {
        'usuarioId': uid,
      },
    );
  } catch (e) {
    debugPrint('Error al aprobar usuario: $e');
    throw Exception('Error al aprobar usuario: $e');
  }
}

Future<void> desbloquearCuenta(String email,
    {required String currentUserId, required String currentUserName}) async {
  try {
    // Eliminar el bloqueo de Firestore
    await db.collection('account_locks').doc(email.toLowerCase()).delete();

    await _auditoriaService.addAuditLog(
      userId: currentUserId,
      userName: currentUserName,
      action: 'DESBLOQUEAR',
      module: 'USUARIOS',
      details: {
        'email': email,
      },
    );

    debugPrint('Cuenta desbloqueada: $email');
  } catch (e) {
    debugPrint('Error al desbloquear cuenta: $e');
    throw Exception('Error al desbloquear cuenta: $e');
  }
}
