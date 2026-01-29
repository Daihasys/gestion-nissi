import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:servicios_nissi/servicios_fb/fb_auditoria.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:latlong2/latlong.dart';

final FbAuditoria _auditoriaService = FbAuditoria();

class RouteService {
  final FirebaseFirestore db = FirebaseFirestore.instance;

  Future<void> saveRoute(String startAddress, String endAddress) async {
    // Obtener la ubicación actual
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        // Manejar el caso en que el usuario niega el permiso
        return;
      }
    }

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    // Obtener las coordenadas del punto final
    LatLng endCoords = await getCoordinatesFromAddress(endAddress);

    // Calcular la distancia
    double distance = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      endCoords.latitude,
      endCoords.longitude,
    );

    // Guardar la ruta en Firestore
    await db.collection('routes').add({
      'startAddress': startAddress,
      'endAddress': endAddress,
      'distance': distance, // Guardar la distancia
      'startLocation': GeoPoint(position.latitude, position.longitude),
      'endLocation': GeoPoint(endCoords.latitude, endCoords.longitude),
    });
  }

  Future<LatLng> getCoordinatesFromAddress(String address) async {
    // Obtener las coordenadas del punto final usando Nominatim
    String url =
        'https://nominatim.openstreetmap.org/search?q=$address&format=json&addressdetails=1';
    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
      var data = json.decode(response.body);
      if (data.isNotEmpty) {
        return LatLng(
          double.parse(data[0]['lat']),
          double.parse(data[0]['lon']),
        );
      }
    }
    throw Exception('No se pudo obtener las coordenadas para la dirección');
  }

  Future<void> updateLocalidad(Map<String, dynamic> localidad, {required String currentUserId, required String currentUserName}) async {
    await db.collection('localidad').doc(localidad['uid']).update({
      'nombre': localidad['ciudad'],
      'estado': localidad['estado'],
    });

    await _auditoriaService.addAuditLog(
      userId: currentUserId,
      userName: currentUserName,
      action: 'MODIFICAR',
      module: 'LOCALIDADES',
      details: {
        'localidadId': localidad['uid'],
        'nuevosDatos': {
          'nombre': localidad['ciudad'],
          'estado': localidad['estado'],
        }
      },
    );
  }

  Future<void> agregarCiudad(
      String nombre, String estado, double latitude, double longitude, {required String currentUserId, required String currentUserName}) async {
    try {
      DocumentReference docRef = await db.collection("localidad").add({
        "nombre": nombre,
        "estado": estado,
        "ubicacion": GeoPoint(latitude, longitude),
        "createdAt": Timestamp.now(),
      });

      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'CREAR',
        module: 'LOCALIDADES',
        details: {
          'localidadId': docRef.id,
          'nombre': nombre,
          'estado': estado,
        },
      );

    } catch (e) {
      throw Exception('Error al agregar ciudad: $e');
    }
  }

  Future<void> borrarLocalidad(String localidadId, {required String currentUserId, required String currentUserName}) async {
    try {
      final doc = await db.collection('localidad').doc(localidadId).get();
      final data = doc.data();

      await db.collection('localidad').doc(localidadId).delete();

      await _auditoriaService.addAuditLog(
        userId: currentUserId,
        userName: currentUserName,
        action: 'ELIMINAR',
        module: 'LOCALIDADES',
        details: {
          'localidadId': localidadId,
          'datosEliminados': data ?? {},
        },
      );
    } catch (e) {
      throw Exception('Error al borrar localidad: $e');
    }
  }
}

class LocalidadesFB {
  static Future<List<Map<String, dynamic>>> cargarLocalidades() async {
    try {
      QuerySnapshot queryLocalidades =
          await FirebaseFirestore.instance.collection('localidad').get();
      return queryLocalidades.docs.map((doc) {
        return {
          "nombre": doc['nombre'],
          "uid": doc.id,
          "estado": doc['estado'],
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }
}
