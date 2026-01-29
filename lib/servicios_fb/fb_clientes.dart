import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:servicios_nissi/servicios_fb/fb_auditoria.dart';
import '../../paginas/clientes/cliente.dart';

// Esta es la conexión a la base de datos
FirebaseFirestore db = FirebaseFirestore.instance;
final FbAuditoria _auditoriaService = FbAuditoria();

Future<bool> existeCliente(String id) async {
  try {
    final doc = await db.collection("cliente").doc(id).get();
    return doc.exists;
  } catch (e) {
    return false;
  }
}

Future<void> agregarCliente(
    String name, String id, String phone,
    String localityName, String email, String address,
    {required String currentUserId, required String currentUserName}) async {
  if (name.isEmpty ||
      id.isEmpty ||
      phone.isEmpty ||
      localityName.isEmpty ||
      email.isEmpty ||
      address.isEmpty) {
    throw Exception('Todos los campos son obligatorios.');
  }

  try {
    if (await existeCliente(id)) {
      throw Exception('Ya existe un cliente con esta identificación.');
    }

    final clienteData = {
      "name": name,
      "id": id,
      "phone": phone,
      "locality": localityName,
      "email": email,
      "address": address,
      "createdAt": FieldValue.serverTimestamp(),
    };

    await db.collection("cliente").doc(id).set(clienteData);

    // Registrar en auditoría
    await _auditoriaService.addAuditLog(
      userId: currentUserId,
      userName: currentUserName,
      action: 'CREAR',
      module: 'CLIENTES',
      details: {
        'clienteId': id,
        'nombre': name,
        'email': email,
      },
    );

  } catch (e) {
    rethrow;
  }
}

Future<Cliente?> obtenerCliente(String uid) async {
  try {
    DocumentSnapshot doc = await db.collection('cliente').doc(uid).get();
    if (doc.exists) {
      return Cliente.fromJson(doc.data() as Map<String, dynamic>, doc.id);
    }
  } catch (e) {
    rethrow;
  }
  return null;
}

Future<void> actualizarCliente(
    String uid,
    String newName,
    String newId,
    String newPhone,
    String newLocalityName,
    String newEmail,
    String newAddress,
    {required String currentUserId, required String currentUserName}) async {
  try {

    final clienteData = {
      "name": newName,
      "id": newId,
      "phone": newPhone,
      "locality": newLocalityName,
      "email": newEmail,
      "address": newAddress,
    };

    await db.collection("cliente").doc(uid).update(clienteData);

    // Registrar en auditoría
    await _auditoriaService.addAuditLog(
      userId: currentUserId,
      userName: currentUserName,
      action: 'MODIFICAR',
      module: 'CLIENTES',
      details: {
        'clienteId': uid,
        'nuevosDatos': clienteData,
      },
    );

  } catch (e) {
    rethrow;
  }
}

Future<void> borrarCliente(String uid, {required String currentUserId, required String currentUserName}) async {
  try {
    // Opcional: obtener los datos del cliente antes de borrarlo para un log más detallado
    final clienteDoc = await db.collection("cliente").doc(uid).get();
    final clienteData = clienteDoc.data();

    await db.collection("cliente").doc(uid).delete();

    // Registrar en auditoría
    await _auditoriaService.addAuditLog(
      userId: currentUserId,
      userName: currentUserName,
      action: 'ELIMINAR',
      module: 'CLIENTES',
      details: {
        'clienteId': uid,
        'datosEliminados': clienteData ?? {},
      },
    );

  } catch (e) {
    rethrow;
  }
}

Future<List<Cliente>> mostrarClientes() async {
  List<Cliente> clientes = [];
  CollectionReference collectionReferenceCliente = db.collection('cliente');

  try {
    QuerySnapshot queryCliente = await collectionReferenceCliente.get();

    for (var doc in queryCliente.docs) {
      final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      String localityName = data['locality'] ?? '';

      if (localityName.isNotEmpty) {
        clientes.add(Cliente.fromJson(data, doc.id));
      }
    }
  } catch (e) {
    rethrow;
  }

  return clientes;
}
