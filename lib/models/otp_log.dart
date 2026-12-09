class OtpLog {
  final String number;
  final String pureOtp;
  final String fullSms;
  final String server;
  final String time;

  OtpLog({
    required this.number,
    required this.pureOtp,
    required this.fullSms,
    required this.server,
    required this.time,
  });

  Map<String, dynamic> toJson() => {
        'number': number,
        'pureOtp': pureOtp,
        'fullSms': fullSms,
        'server': server,
        'time': time,
      };

  factory OtpLog.fromJson(Map<String, dynamic> json) => OtpLog(
        number: json['number'] ?? '',
        pureOtp: json['pureOtp'] ?? '',
        fullSms: json['fullSms'] ?? '',
        server: json['server'] ?? '',
        time: json['time'] ?? '',
      );
}
