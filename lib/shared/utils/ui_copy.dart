abstract final class UiCopy {
  static String statusLabel(String value) {
    switch (value.toLowerCase()) {
      case 'aktif':
        return 'Aktif';
      case 'nonaktif':
      case 'inactive':
        return 'Tidak Aktif';
      case 'pending':
        return 'Menunggu';
      case 'berhasil':
      case 'successful':
        return 'Berhasil';
      case 'dibatalkan':
      case 'cancelled':
        return 'Dibatalkan';
      case 'disetujui':
        return 'Disetujui';
      case 'ditolak':
        return 'Ditolak';
      case 'draft':
        return 'Draft';
      case 'posted':
        return 'Sudah diposting';
      case 'dipesan':
        return 'Dipesan';
      case 'belum_diterima':
        return 'Belum diterima';
      case 'diterima_sebagian':
        return 'Diterima sebagian';
      case 'selesai_diterima':
        return 'Selesai diterima';
      case 'belum_lunas':
        return 'Belum lunas';
      case 'lunas':
        return 'Lunas';
      default:
        return _humanizeUnknown(value);
    }
  }

  static String _humanizeUnknown(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return 'Belum tersedia';
    return normalized
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  static String emptyList({
    required String entity,
    required bool hasCriteria,
    String? initialMessage,
  }) => hasCriteria
      ? '$entity tidak ditemukan dengan pencarian atau filter yang dipilih.'
      : (initialMessage ?? 'Belum ada $entity.');
}
