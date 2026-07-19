import 'model_utils.dart';

class VoucherModel {
  final String id;
  final String code;
  final double discount;
  final double minOrder;
  final double? maxDiscount;
  final int? usageLimit;
  final int usedCount;
  final bool isActive;

  VoucherModel({
    required this.id,
    required this.code,
    required this.discount,
    required this.minOrder,
    this.maxDiscount,
    this.usageLimit,
    this.usedCount = 0,
    this.isActive = true,
  });

  factory VoucherModel.fromJson(Map<String, dynamic> json) {
    final activeValue = json['isActive'] ?? json['IsActive'];
    return VoucherModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      code: (json['code'] ?? json['Code'] ?? '').toString(),
      discount: (json['discount'] ?? json['Discount'] as num?)?.toDouble() ?? 0,
      minOrder: (json['minOrder'] ?? json['MinOrder'] as num?)?.toDouble() ?? 0,
      maxDiscount: (json['maxDiscount'] ?? json['MaxDiscount'] as num?)
          ?.toDouble(),
      usageLimit:
          json.containsKey('usageLimit') || json.containsKey('UsageLimit')
          ? ModelUtils.readInt(json['usageLimit'] ?? json['UsageLimit'])
          : null,
      usedCount: ModelUtils.readInt(json['usedCount'] ?? json['UsedCount']),
      isActive: activeValue == null
          ? true
          : ModelUtils.readBool(activeValue, fallback: true),
    );
  }

  bool get hasRemainingUses => usageLimit == null || usedCount < usageLimit!;
  bool get canShow => isActive && hasRemainingUses;

  String get title => 'Mã $code';
  String get description => 'Đơn tối thiểu ${ModelUtils.formatVnd(minOrder)}';
}
