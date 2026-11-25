class TransactionReceiptData {
  const TransactionReceiptData({
    required this.title,
    required this.code,
    required this.date,
    required this.method,
    required this.status,
    required this.total,
    required this.lines,
    this.operator,
    this.member,
    this.memberCode,
    this.duration,
    this.membershipStart,
    this.membershipEnd,
  });

  final String title;
  final String code;
  final String? date;
  final String method;
  final String status;
  final String total;
  final String? operator;
  final String? member;
  final String? memberCode;
  final int? duration;
  final String? membershipStart;
  final String? membershipEnd;
  final List<TransactionReceiptLine> lines;
}

class TransactionReceiptLine {
  const TransactionReceiptLine({
    required this.name,
    required this.quantity,
    required this.subtotal,
  });

  final String name;
  final String quantity;
  final String subtotal;
}
