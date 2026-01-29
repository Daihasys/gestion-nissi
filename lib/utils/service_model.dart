class Service {
  late final String id;
  late final String uniqueId;
  late final String name;
  late final String serial;
  late final String serviceName;
  late final double price;
  String? currency;
  String description;
  String? localidad;
  String? bienId;
  final String? clientId;

  Service({
    required this.id,
    required this.uniqueId,
    required this.name,
    required this.serial,
    required this.serviceName,
    required this.price,
    this.currency,
    this.description = '',
    this.localidad,
    this.bienId,
    this.clientId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'uniqueId': uniqueId,
        'name': name,
        'serial': serial,
        'serviceName': serviceName,
        'price': price,
        'currency': currency,
        'description': description,
        'localidad': localidad,
        'bienId': bienId,
        'clientId': clientId,
      };

  factory Service.fromMap(Map<String, dynamic> map) {
    return Service(
      id: map['id'] ?? '',
      uniqueId: map['uniqueId'] ?? '',
      name: map['name'] ?? '',
      serial: map['serial'] ?? '',
      serviceName: map['serviceName'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
      currency: map['currency'],
      description: map['description'] ?? '',
      localidad: map['localidad'],
      bienId: map['bienId'],
      clientId: map['clientId'],
    );
  }

  Service copyWith({
    String? id,
    String? uniqueId,
    String? name,
    String? serial,
    String? serviceName,
    double? price,
    String? currency,
    String? description,
    String? localidad,
    String? bienId,
    String? clientId,
  }) {
    return Service(
      id: id ?? this.id,
      uniqueId: uniqueId ?? this.uniqueId,
      name: name ?? this.name,
      serial: serial ?? this.serial,
      serviceName: serviceName ?? this.serviceName,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      description: description ?? this.description,
      localidad: localidad ?? this.localidad,
      bienId: bienId ?? this.bienId,
      clientId: clientId ?? this.clientId,
    );
  }
}
