export '../../../../shared/models/pagination.dart';
export '../../../categories/data/models/category_model.dart';
export '../../../members/data/models/member_model.dart';
export '../../../packages/data/models/membership_package_model.dart';
export '../../../products/data/models/product_model.dart';
export '../../../suppliers/data/models/supplier_model.dart';

String formatRupiah(String value) {
  final amount = double.tryParse(value.replaceAll(',', '')) ?? 0;
  final whole = amount.round().toString();
  final grouped = whole.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp$grouped';
}

String formatDisplayDate(String value) {
  final parts = value.split('-');
  return parts.length == 3 ? '${parts[2]}-${parts[1]}-${parts[0]}' : value;
}
