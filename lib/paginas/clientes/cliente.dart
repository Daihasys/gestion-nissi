import 'package:cloud_firestore/cloud_firestore.dart';

class Cliente {
  final String uid;
  final String name;
  final String id;
  final String phone;
  final String email;
  final String address;
  final String locality;
  final String localityId;
  final DateTime createdAt;

  Cliente({
    required this.uid,
    required this.name,
    required this.id,
    required this.phone,
    required this.email,
    required this.address,
    required this.locality,
    required this.localityId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'id': id,
      'phone': phone,
      'email': email,
      'address': address,
      'locality': locality,
      'localityId': localityId,
      'createdAt': createdAt,
    };
  }

  factory Cliente.fromJson(Map<String, dynamic> json, String uid) {
    return Cliente(
      uid: uid,
      name: json['name'] ?? '',
      id: json['id'] ?? '',
      phone: json['phone'] ?? '',
      email: json['email'] ?? '',
      address: json['address'] ?? '',
      locality: json['locality'] ?? '',
      localityId: json['localityId'] ?? '',
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
