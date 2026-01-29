import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

FirebaseFirestore db = FirebaseFirestore.instance;

// Crear registro de bloqueo de cuenta
Future<void> createAccountLock(String email,
    {String? userId, String? userName}) async {
  try {
    await db.collection('account_locks').doc(email.toLowerCase()).set({
      'email': email.toLowerCase(),
      'userId': userId,
      'userName': userName ?? 'Usuario desconocido',
      'blockedAt': FieldValue.serverTimestamp(),
      'attemptCount': 5,
    });

    debugPrint('Bloqueo creado para: $email');

    // Crear notificación para administradores
    await db.collection('notificaciones').add({
      'tipo': 'CUENTA_BLOQUEADA',
      'email': email.toLowerCase(),
      'userName': userName ?? 'Usuario desconocido',
      'timestamp': FieldValue.serverTimestamp(),
      'leida': false,
      'para': 'administradores',
    });

    debugPrint('Notificación creada para cuenta bloqueada: $email');
  } catch (e) {
    debugPrint('Error al crear bloqueo de cuenta: $e');
  }
}

// Eliminar bloqueo de cuenta
Future<void> removeAccountLock(String email) async {
  try {
    await db.collection('account_locks').doc(email.toLowerCase()).delete();
    debugPrint('Bloqueo eliminado para: $email');
  } catch (e) {
    debugPrint('Error al eliminar bloqueo de cuenta: $e');
    throw Exception('Error al desbloquear cuenta: $e');
  }
}

// Obtener información de bloqueo
Future<DocumentSnapshot?> getAccountLock(String email) async {
  try {
    final doc =
        await db.collection('account_locks').doc(email.toLowerCase()).get();
    return doc.exists ? doc : null;
  } catch (e) {
    debugPrint('Error al obtener bloqueo de cuenta: $e');
    return null;
  }
}

// Stream de todas las cuentas bloqueadas
Stream<QuerySnapshot> getAllLockedAccounts() {
  return db
      .collection('account_locks')
      .orderBy('blockedAt', descending: true)
      .snapshots();
}

// Verificar si una cuenta está bloqueada en Firestore
Future<bool> isAccountLockedInFirestore(String email) async {
  try {
    final doc =
        await db.collection('account_locks').doc(email.toLowerCase()).get();
    return doc.exists;
  } catch (e) {
    debugPrint('Error al verificar bloqueo en Firestore: $e');
    return false;
  }
}
