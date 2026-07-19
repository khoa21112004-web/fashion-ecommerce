import '../models/address_model.dart';
import 'api_client.dart';

class LocalAddressService {
  LocalAddressService._();
  static final LocalAddressService instance = LocalAddressService._();

  final ApiClient _api = ApiClient.instance;

  Future<List<Map<String, dynamic>>> getAddresses(String uid) async {
    final raw = await _api.getList('/api/addresses/user/$uid');
    return raw
        .whereType<Map<String, dynamic>>()
        .map((e) => AddressModel.fromMap(e).toMap())
        .toList();
  }

  Future<Map<String, dynamic>?> getDefaultAddress(String uid) async {
    try {
      final raw = await _api.getMap('/api/addresses/user/$uid/default');
      if (raw.isEmpty) return null;
      return AddressModel.fromMap(raw).toMap();
    } catch (_) {
      return null;
    }
  }

  Future<void> addAddress({
    required String uid,
    required Map<String, dynamic> address,
  }) async {
    final model = AddressModel.fromMap({...address, 'userId': uid});
    await _api.post('/api/addresses', model.toMap());
  }

  Future<void> setDefault({
    required String uid,
    required String addressId,
  }) async {
    await _api.put('/api/addresses/user/$uid/default/$addressId', {});
  }
}
