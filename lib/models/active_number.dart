class ActiveNumber {
  final String id; // unique local id
  final String server; // 'ZebraSMS' or 'MKNetwork'
  final String number;
  final String range;
  final String status; // 'pending', 'success', 'expired'
  final String otp;
  final String fullSms;
  final DateTime expiresAt;
  final int? requestId; // for MK

  ActiveNumber({
    required this.id,
    required this.server,
    required this.number,
    required this.range,
    required this.status,
    this.otp = '',
    this.fullSms = '',
    required this.expiresAt,
    this.requestId,
  });

  Duration get timeLeft {
    final diff = expiresAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  bool get isExpired => status == 'expired' || timeLeft == Duration.zero;

  Map<String, dynamic> toJson() => {
        'id': id,
        'server': server,
        'number': number,
        'range': range,
        'status': status,
        'otp': otp,
        'fullSms': fullSms,
        'expiresAt': expiresAt.toIso8601String(),
        'requestId': requestId,
      };

  factory ActiveNumber.fromJson(Map<String, dynamic> json) => ActiveNumber(
        id: json['id'] ?? '',
        server: json['server'] ?? '',
        number: json['number'] ?? '',
        range: json['range'] ?? '',
        status: json['status'] ?? 'pending',
        otp: json['otp'] ?? '',
        fullSms: json['fullSms'] ?? '',
        expiresAt: DateTime.parse(json['expiresAt'] ?? DateTime.now().toIso8601String()),
        requestId: json['requestId'],
      );

  ActiveNumber copyWith({
    String? status,
    String? otp,
    String? fullSms,
  }) =>
      ActiveNumber(
        id: id,
        server: server,
        number: number,
        range: range,
        status: status ?? this.status,
        otp: otp ?? this.otp,
        fullSms: fullSms ?? this.fullSms,
        expiresAt: expiresAt,
        requestId: requestId,
      );
}
