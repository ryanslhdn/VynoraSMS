class LamixNumber {
  String number;
  String country;
  String rangePrefix;
  List<String> services;
  DateTime addedAt;
  DateTime? lastUsedAt;

  LamixNumber({
    required this.number,
    required this.country,
    this.rangePrefix = '',
    List<String>? services,
    DateTime? addedAt,
    this.lastUsedAt,
  })  : services = services ?? [],
        addedAt = addedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'number': number,
        'country': country,
        'rangePrefix': rangePrefix,
        'services': services,
        'addedAt': addedAt.toIso8601String(),
        'lastUsedAt': lastUsedAt?.toIso8601String(),
      };

  factory LamixNumber.fromJson(Map<String, dynamic> json) => LamixNumber(
        number: json['number'] ?? '',
        country: json['country'] ?? 'Unknown',
        rangePrefix: json['rangePrefix'] ?? '',
        services: List<String>.from(json['services'] ?? []),
        addedAt: json['addedAt'] != null ? DateTime.parse(json['addedAt']) : DateTime.now(),
        lastUsedAt: json['lastUsedAt'] != null ? DateTime.parse(json['lastUsedAt']) : null,
      );

  LamixNumber copyWith({
    String? number,
    String? country,
    String? rangePrefix,
    List<String>? services,
    DateTime? addedAt,
    DateTime? lastUsedAt,
  }) =>
      LamixNumber(
        number: number ?? this.number,
        country: country ?? this.country,
        rangePrefix: rangePrefix ?? this.rangePrefix,
        services: services ?? List<String>.from(this.services),
        addedAt: addedAt ?? this.addedAt,
        lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      );
}
