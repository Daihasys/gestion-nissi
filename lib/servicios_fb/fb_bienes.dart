import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:servicios_nissi/servicios_fb/fb_auditoria.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

FirebaseFirestore db = FirebaseFirestore.instance;
final FbAuditoria _auditoriaService = FbAuditoria();

// Agregar esta clase al inicio del archivo
class FbBienes {
  // Método para agregar bien mejorado
  Future<void> agregarBien({
    required String tipo,
    String? serial,
    String? descripcion,
    String? estado,
    String? direccion,
    required String localidadId,
    required String clientId,
    String? imagen,
    required String currentUserId,
    required String currentUserName,
  }) async {
    try {
      DocumentReference clientDocRef = db.collection("cliente").doc(clientId);

      // Obtener el nombre de la localidad
      DocumentSnapshot localidadDoc =
          await db.collection("localidad").doc(localidadId).get();
      String localidadNombre = '';
      if (localidadDoc.exists) {
        localidadNombre =
            (localidadDoc.data() as Map<String, dynamic>)['nombre'] ?? '';
      }

      // Crear el documento del bien
      DocumentReference docRef = await clientDocRef.collection("bienes").add({
        "serial": serial ?? '',
        "descripcion": descripcion ?? '',
        "estado": estado ?? 'Activo',
        "localidadId": localidadId,
        "localidad": localidadNombre,
        "tipoBienId": tipo,
        "direccion": direccion ?? '',
        "createdAt": Timestamp.now(),
      });

      // Registrar en auditoría
      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'CREAR',
        module: 'BIENES',
        details: {
          'clienteId': clientId,
          'bienId': docRef.id,
          'descripcion': descripcion ?? '',
          'serial': serial ?? '',
        },
      );

      // Subir imagen si existe
      if (imagen != null) {
        String imageUrl = await subirImagen(XFile(imagen), docRef.id);
        await docRef.update({'imagenUrl': imageUrl});
      }
    } catch (e) {
      debugPrint('Error al agregar bien: $e');
      rethrow;
    }
  }

  // Método para actualizar bien mejorado
  Future<void> actualizarBien(
      String clientId, String bienId, Map<String, dynamic> data,
      {required String currentUserId, required String currentUserName}) async {
    try {
      // Obtener el nombre de la localidad si se está actualizando
      if (data['localidadId'] != null) {
        DocumentSnapshot localidadDoc =
            await db.collection("localidad").doc(data['localidadId']).get();
        if (localidadDoc.exists) {
          data['localidad'] =
              (localidadDoc.data() as Map<String, dynamic>)['nombre'];
        }
      }

      // Obtener el nombre del tipo de bien si se está actualizando
      if (data['tipoBienId'] != null) {
        DocumentSnapshot tipoBienDoc =
            await db.collection("tipo_bien").doc(data['tipoBienId']).get();
        if (tipoBienDoc.exists) {
          data['tipoBienNombre'] =
              (tipoBienDoc.data() as Map<String, dynamic>)['nombre'];
        }
      }

      // Sanitizar datos
      Map<String, dynamic> sanitizedData = {};
      data.forEach((key, value) {
        if (value != null) {
          sanitizedData[key] = value;
        }
      });

      // Actualizar el documento
      await db
          .collection("cliente")
          .doc(clientId)
          .collection("bienes")
          .doc(bienId)
          .update(sanitizedData);

      // Registrar en auditoría
      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'MODIFICAR',
        module: 'BIENES',
        details: {
          'clienteId': clientId,
          'bienId': bienId,
          'datosActualizados': sanitizedData,
        },
      );

    } catch (e) {
      debugPrint('Error al actualizar el bien: $e');
      rethrow;
    }
  }

  // Método para obtener un bien específico
  Future<Map<String, dynamic>?> obtenerBien(
      String clientId, String bienId) async {
    try {
      DocumentSnapshot doc = await db
          .collection("cliente")
          .doc(clientId)
          .collection("bienes")
          .doc(bienId)
          .get();

      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['uid'] = doc.id;
        return data;
      }
      return null;
    } catch (e) {
      debugPrint('Error al obtener el bien: $e');
      rethrow;
    }
  }

  // Método para subir imagen mejorado
  Future<String> subirImagen(XFile pickedFile, String docId) async {
    try {
      final storageRef =
          FirebaseStorage.instance.ref().child('bienes/$docId.jpg');
      await storageRef.putFile(File(pickedFile.path));
      return await storageRef.getDownloadURL();
    } catch (e) {
      debugPrint('Error al subir imagen: $e');
      rethrow;
    }
  }
}

// Función para mostrar bienes
Future<List<Map<String, dynamic>>> mostrarBienes(String clientId) async {
  List<Map<String, dynamic>> bienes = [];
  CollectionReference collectionReferenceBienes =
      db.collection("cliente").doc(clientId).collection("bienes");

  // Obtener los bienes
  QuerySnapshot queryBienes = await collectionReferenceBienes.get();

  for (var doc in queryBienes.docs) {
    final bienData = doc.data() as Map<String, dynamic>;
    bienData['uid'] = doc.id; // Añadir uid a cada bien
    bienes.add(bienData);
  }

  return bienes;
}

// Función para borrar un bien
Future<void> borrarBien(String clientId, String uid, {required String currentUserId, required String currentUserName}) async {
  try {
    // Obtener referencia al documento del bien
    DocumentReference bienRef = FirebaseFirestore.instance
        .collection('cliente')
        .doc(clientId)
        .collection('bienes')
        .doc(uid);

    // Obtener el documento antes de borrarlo
    DocumentSnapshot bienDoc = await bienRef.get();

    if (bienDoc.exists) {
      final bienData = bienDoc.data() as Map<String, dynamic>;
      String? imagenUrl = bienData['imagenUrl'];

      // Borrar el documento
      await bienRef.delete();
      debugPrint('Bien borrado con éxito: $uid');

      // Registrar en auditoría
      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'ELIMINAR',
        module: 'BIENES',
        details: {
          'clienteId': clientId,
          'bienId': uid,
          'datosEliminados': bienData,
        },
      );

      // Borrar la imagen si existe
      if (imagenUrl != null && imagenUrl.isNotEmpty) {
        try {
          final storageRef =
              FirebaseStorage.instance.ref().child('bienes/$uid.jpg');
          await storageRef.delete();
          debugPrint('Imagen borrada con éxito: bienes/$uid.jpg');
        } catch (e) {
          debugPrint('Error al borrar la imagen: $e');
          // Continuar incluso si hay error al borrar la imagen
        }
      }
    }
  } catch (e) {
    debugPrint('Error al borrar el bien: $e');
    throw Exception('Error al borrar el bien: $e');
  }
}

// Funciones para Tipo de Bien
Future<void> agregarTipoBien(String nombre, {required String currentUserId, required String currentUserName}) async {
  try {
    DocumentReference docRef = await db.collection("tipo_bien").add({
      "nombre": nombre,
      "createdAt": Timestamp.now(), // Agregar timestamp de creación
    });

    await _auditoriaService.addAuditLog(
      userId: currentUserId,
      userName: currentUserName,
      action: 'CREAR',
      module: 'TIPOS_BIEN',
      details: {
        'tipoBienId': docRef.id,
        'nombre': nombre,
      },
    );

  } catch (e) {
    throw Exception('Error al agregar tipo de bien: $e');
  }
}

// Función para mostrar tipos de bienes
Future<List<Map<String, dynamic>>> mostrarTiposBien() async {
  List<Map<String, dynamic>> tiposBien = [];
  QuerySnapshot queryTiposBien = await db.collection("tipo_bien").get();

  for (var doc in queryTiposBien.docs) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    final tipo = {
      "nombre": data['nombre'],
      "uid": doc.id,
      "createdAt": data['createdAt'] ?? Timestamp.now(), // Incluir createdAt
    };
    tiposBien.add(tipo);
  }

  return tiposBien;
}

// Función para obtener el nombre de un tipo de bien
Future<String> obtenerNombreTipoBien(String tipoBienId) async {
  DocumentSnapshot tipoBienDoc =
      await db.collection("tipo_bien").doc(tipoBienId).get();

  if (tipoBienDoc.exists && tipoBienDoc.data() != null) {
    return (tipoBienDoc.data() as Map<String, dynamic>)['nombre'] ??
        'Nombre no disponible';
  }

  return 'Nombre no disponible'; // Retornar un valor por defecto si no se encuentra
}

Future<List<Map<String, dynamic>>> mostrarBienesConLocalidad(
    String clientId) async {
  List<Map<String, dynamic>> bienes = await mostrarBienes(clientId);

  for (var bien in bienes) {
    String? localidadId = bien['localidadId'];

    if (localidadId != null) {
      DocumentSnapshot localidadDoc = await FirebaseFirestore.instance
          .collection('localidad')
          .doc(localidadId)
          .get();

      if (localidadDoc.exists && localidadDoc.data() != null) {
        String localidadName =
            (localidadDoc.data() as Map<String, dynamic>)['nombre'] ??
                'Nombre no disponible';
        bien['localidadName'] = localidadName;
      } else {
        bien['localidadName'] = 'Localidad no disponible';
      }
    } else {
      bien['localidadName'] = 'Localidad no disponible';
    }

    // Asegúrate de que el serial esté presente
    bien['serial'] = bien['serial'] ?? 'Serial no disponible';

    String? tipoBienId = bien['tipoBienId'];
    if (tipoBienId != null) {
      String tipoBienNombre = await obtenerNombreTipoBien(tipoBienId);
      bien['tipoBienNombre'] = tipoBienNombre;
    } else {
      bien['tipoBienNombre'] = 'Tipo de bien no disponible';
    }

    bien['uid'] = bien['uid'];
  }

  return bienes;
}

// Función para borrar un tipo de bien
Future<void> borrarTipoBien(String tipoBienId, {required String currentUserId, required String currentUserName}) async {
  try {
    final doc = await FirebaseFirestore.instance.collection("tipo_bien").doc(tipoBienId).get();
    final data = doc.data();

    await FirebaseFirestore.instance
        .collection("tipo_bien")
        .doc(tipoBienId)
        .delete();

    await _auditoriaService.addAuditLog(
      userId: currentUserId,
      userName: currentUserName,
      action: 'ELIMINAR',
      module: 'TIPOS_BIEN',
      details: {
        'tipoBienId': tipoBienId,
        'datosEliminados': data ?? {},
      },
    );

    debugPrint('Tipo de bien borrado con éxito: $tipoBienId');
  } catch (e) {
    debugPrint('Error al borrar tipo de bien: $e');
    throw Exception('Error al borrar tipo de bien: $e');
  }
}
