class FacturaService {
  final String id;
  final String uniqueId;
  final String name;
  final String serial;
  final String serviceName;
  final double price;
  final String? currency;
  final String description;
  final String? localidad;
  final String? bienId;
  final List<Map<String, dynamic>>? extras;

  const FacturaService({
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
    this.extras,
  });

  factory FacturaService.fromMap(Map<String, dynamic> map) => FacturaService(
        id: map['id'] ?? '',
        uniqueId: map['uniqueId'] ?? '',
        name: map['name'] ?? '',
        serial: map['serial'] ?? '',
        serviceName: map['serviceName'] ?? '',
        price: (map['price'] as num?)?.toDouble() ?? 0.0,
        currency: map['currency'] as String?,
        description: map['description'] ?? '',
        localidad: map['localidad'] as String?,
        bienId: map['bienId'] as String?,
        extras: (map['extras'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );

  Map<String, dynamic> toMap() => {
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
        'extras': extras,
      };

  // Alias para mantener compatibilidad
  Map<String, dynamic> toJson() => toMap();

  @override
  String toString() =>
      'FacturaService(name: $name, serviceName: $serviceName, price: $price)';

  // Método para calcular impuestos
  Map<String, double> calculateTaxes() {
    // Calcular subtotal (precio del servicio + suma de extras)
    double extrasTotal = extras?.fold<double>(
            0.0,
            (double sum, Map<String, dynamic> extra) =>
                sum + ((extra['price'] as num?)?.toDouble() ?? 0.0)) ??
        0.0;

    double subtotal = price + extrasTotal;
    double iva = subtotal * 0.16; // 16% IVA
    double igtf = currency == 'Dólares'
        ? subtotal * 0.03
        : 0.0; // 3% IGTF solo para dólares
    double total = subtotal + iva + igtf;

    return {'subtotal': subtotal, 'iva': iva, 'igtf': igtf, 'total': total};
  }

  // Método para obtener el total con impuestos
  double getTotalWithTaxes() {
    var taxes = calculateTaxes();
    return taxes['total'] ?? 0.0;
  }
}
