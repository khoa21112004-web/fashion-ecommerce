import '../models/voucher_model.dart';
import 'api_client.dart';

class VoucherService {
  VoucherService._();
  static final VoucherService instance = VoucherService._();

  Future<List<VoucherModel>> getAllVouchers() async {
    final res = await ApiClient.instance.get('/api/Voucher');

    final list = res['data'] as List;

    return list
        .map((e) => VoucherModel.fromJson(e as Map<String, dynamic>))
        .where((voucher) => voucher.canShow)
        .toList();
  }
}
