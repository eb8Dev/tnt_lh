/// Where a pickup order is collected, from the server; [code] only once it's
/// ready, for the customer to show at the counter.
class PickupPoint {
  final String store;
  final String address;
  final String? phone;
  final double? lat;
  final double? lng;
  final String? code;

  const PickupPoint({
    required this.store,
    required this.address,
    this.phone,
    this.lat,
    this.lng,
    this.code,
  });

  static PickupPoint? from(dynamic json) {
    if (json is! Map) return null;
    return PickupPoint(
      store: json['store']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      phone: json['phone']?.toString(),
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      code: json['code']?.toString(),
    );
  }

  Uri get directions => Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=${lat != null && lng != null ? '$lat,$lng' : Uri.encodeComponent('$store $address')}',
  );
}
