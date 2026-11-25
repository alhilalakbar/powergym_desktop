import 'dart:typed_data';

import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';

enum EscPosFontMode { normal, doubleWidth, doubleWidthAndHeight }

class ReceiptEscPosRenderer {
  static const int baseColumns = 32;
  static const List<int> _initialize = [0x1B, 0x40];
  static const List<int> _left = [0x1B, 0x61, 0x00];
  static const List<int> _center = [0x1B, 0x61, 0x01];
  static const List<int> _boldOn = [0x1B, 0x45, 0x01];
  static const List<int> _boldOff = [0x1B, 0x45, 0x00];
  static const List<int> _normalSize = [0x1D, 0x21, 0x00];
  static const List<int> _doubleWidthHeight = [0x1D, 0x21, 0x11];
  static const List<int> _feed = [0x0A, 0x0A, 0x0A];

  static Uint8List render(ReceiptData data) =>
      Uint8List.fromList(renderBytes(data));

  static List<int> renderBytes(ReceiptData data) {
    final out = <int>[..._initialize];
    out.addAll(_center);
    out.addAll(_boldOn);
    out.addAll(_doubleWidthHeight);
    out.addAll(_text('POWER GYM', mode: EscPosFontMode.doubleWidthAndHeight));
    out.addAll(_normalSize);
    out.addAll(_boldOff);
    out.addAll(_centerText(data.receiptTitle));
    out.addAll(_divider());
    out.addAll(_left);
    out.addAll(_line('Kode', data.transactionCode));
    out.addAll(_line('Tanggal', formatApiDateTime(data.transactionDate)));

    if (data.memberName != null) {
      out.addAll(_line('Member', data.memberName!));
    }
    if (data.memberCode != null) {
      out.addAll(_line('Kode member', data.memberCode!));
    }
    if (data.membershipPackage != null) {
      out.addAll(_line('Paket', data.membershipPackage!));
    }
    if (data.membershipDuration != null &&
        data.membershipDurationUnit != null) {
      out.addAll(
        _line(
          'Durasi',
          '${data.membershipDuration} ${_durationUnit(data.membershipDurationUnit!)}',
        ),
      );
    }
    if (data.membershipPeriod != null) {
      out.addAll(
        _line(
          'Periode',
          '${formatApiDate(data.membershipPeriod!.startDate)} - ${formatApiDate(data.membershipPeriod!.endDate)}',
        ),
      );
    }

    out.addAll(_divider());
    for (final line in data.transactionLines) {
      out.addAll(_productName(line.itemName));
      out.addAll(
        _productLine(
          '${line.quantity} x ${formatRupiahValue(line.unitPrice)}',
          formatRupiahValue(line.subtotal),
        ),
      );
    }
    out.addAll(_divider());
    out.addAll(_boldOn);
    out.addAll(_line('TOTAL', formatRupiahValue(data.totalAmount)));
    out.addAll(_boldOff);
    out.addAll(_line('Metode', _method(data.paymentMethod)));
    out.addAll(_line('Status', _status(data.paymentStatus)));
    if (data.successfulAt != null) {
      out.addAll(_line('Berhasil', formatApiDateTime(data.successfulAt)));
    }
    out.addAll(_divider());
    out.addAll(
      _centerText(
        data.paymentStatus == ReceiptPaymentStatus.successful
            ? 'Terima kasih.'
            : _status(data.paymentStatus),
      ),
    );
    out.addAll(_left);
    out.addAll(_feed);
    return out;
  }

  static int effectiveColumns(EscPosFontMode mode) {
    final multiplier = switch (mode) {
      EscPosFontMode.normal => 1,
      EscPosFontMode.doubleWidth => 2,
      EscPosFontMode.doubleWidthAndHeight => 2,
    };
    return baseColumns ~/ multiplier;
  }

  static List<int> _text(
    String value, {
    EscPosFontMode mode = EscPosFontMode.normal,
  }) {
    final lines = _wrap(value, width: effectiveColumns(mode));
    return [...lines.join('\n').codeUnits, 0x0A];
  }

  static List<int> _centerText(String value) => [
    ..._center,
    ..._text(value),
    ..._left,
  ];

  static List<int> _divider() => [
    ..._left,
    ...List<int>.filled(effectiveColumns(EscPosFontMode.normal), 0x2D),
    0x0A,
  ];

  static List<int> _line(String label, String value) {
    final safeLabel = _safe(label);
    final prefix = '$safeLabel:';
    final valueWidth =
        effectiveColumns(EscPosFontMode.normal) - prefix.length - 1;
    final values = _wrap(_safe(value), width: valueWidth);
    final lines = <String>[
      '$prefix ${values.first.padLeft(valueWidth)}',
      ...values.skip(1).map((line) => '${' ' * (prefix.length + 1)}$line'),
    ];
    return [...lines.join('\n').codeUnits, 0x0A];
  }

  static List<int> _productName(String value) => [
    ..._wrap(_safe(value)).join('\n').codeUnits,
    0x0A,
  ];

  static List<int> _productLine(String left, String right) {
    final width = effectiveColumns(EscPosFontMode.normal);
    final safeLeft = _safe(left);
    final safeRight = _safe(right);
    if (safeLeft.length + safeRight.length + 1 <= width) {
      final spaces = width - safeLeft.length - safeRight.length;
      return '${safeLeft.padRight(safeLeft.length + spaces)}$safeRight\n'
          .codeUnits;
    }
    return [...safeLeft.codeUnits, 0x0A, ..._line('Subtotal', safeRight)];
  }

  static List<String> _wrap(String value, {int width = baseColumns}) {
    final safe = _safe(value.trim());
    if (safe.isEmpty) return const [''];
    final lines = <String>[];
    var current = '';
    for (final word in safe.split(RegExp(r'\s+'))) {
      if (word.length > width) {
        if (current.isNotEmpty) {
          lines.add(current);
          current = '';
        }
        for (var start = 0; start < word.length; start += width) {
          final end = (start + width < word.length)
              ? start + width
              : word.length;
          if (end == word.length) {
            current = word.substring(start, end);
          } else {
            lines.add(word.substring(start, end));
          }
        }
        continue;
      }
      final candidate = current.isEmpty ? word : '$current $word';
      if (candidate.length > width && current.isNotEmpty) {
        lines.add(current);
        current = word;
      } else {
        current = candidate;
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines.isEmpty ? const [''] : lines;
  }

  static String _safe(String value) =>
      value.replaceAll('×', 'x').replaceAll(RegExp(r'[^\x20-\x7E]'), '?');

  static String _status(ReceiptPaymentStatus status) => switch (status) {
    ReceiptPaymentStatus.successful => 'BERHASIL',
    ReceiptPaymentStatus.pending => 'BELUM DIBAYAR',
    ReceiptPaymentStatus.cancelled => 'DIBATALKAN',
    ReceiptPaymentStatus.unknown => 'STATUS TIDAK DIKETAHUI',
  };

  static String _method(ReceiptPaymentMethod method) => switch (method) {
    ReceiptPaymentMethod.cash => 'TUNAI',
    ReceiptPaymentMethod.qris => 'QRIS',
    ReceiptPaymentMethod.unknown => 'TIDAK DIKETAHUI',
  };

  static String _durationUnit(MembershipDurationUnit unit) => switch (unit) {
    MembershipDurationUnit.month => 'bulan',
  };
}
