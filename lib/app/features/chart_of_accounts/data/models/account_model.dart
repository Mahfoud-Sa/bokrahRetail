import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';

/// Data model handling JSON serialization between local storage / REST API
/// and [AccountEntity].
class AccountModel extends AccountEntity {
  const AccountModel({
    required super.id,
    required super.code,
    required super.nameAr,
    required super.nameEn,
    super.parentId,
    required super.accountType,
    required super.normalBalance,
    required super.isPosting,
    required super.level,
    super.isActive = true,
    super.currentBalance = 0.0,
    super.hasTransactions = false,
    required super.createdAt,
    required super.updatedAt,
  });

  factory AccountModel.fromEntity(AccountEntity entity) {
    return AccountModel(
      id: entity.id,
      code: entity.code,
      nameAr: entity.nameAr,
      nameEn: entity.nameEn,
      parentId: entity.parentId,
      accountType: entity.accountType,
      normalBalance: entity.normalBalance,
      isPosting: entity.isPosting,
      level: entity.level,
      isActive: entity.isActive,
      currentBalance: entity.currentBalance,
      hasTransactions: entity.hasTransactions,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    final rawType = json['account_type'] ?? json['accountType'];
    final accountType = rawType is int
        ? AccountType.fromCode(rawType)
        : AccountType.fromName(rawType?.toString() ?? 'asset');

    final rawNormal = json['normal_balance'] ?? json['normalBalance'];
    final normalBalance = rawNormal is int
        ? NormalBalance.fromCode(rawNormal)
        : rawNormal != null
        ? NormalBalance.fromName(rawNormal.toString())
        : accountType.defaultNormalBalance;

    final now = DateTime.now();
    return AccountModel(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      nameAr: (json['name_ar'] ?? json['nameAr'] ?? '').toString(),
      nameEn: (json['name_en'] ?? json['nameEn'] ?? '').toString(),
      parentId: (json['parent_id'] ?? json['parentId'])?.toString(),
      accountType: accountType,
      normalBalance: normalBalance,
      isPosting: (json['is_posting'] ?? json['isPosting'] ?? true) as bool,
      level: (json['level'] as num?)?.toInt() ?? 1,
      isActive: (json['is_active'] ?? json['isActive'] ?? true) as bool,
      currentBalance:
          (json['current_balance'] ?? json['currentBalance'] ?? 0.0 as num)
              .toDouble(),
      hasTransactions:
          (json['has_transactions'] ?? json['hasTransactions'] ?? false)
              as bool,
      createdAt:
          DateTime.tryParse(
            (json['created_at'] ?? json['createdAt'] ?? '').toString(),
          ) ??
          now,
      updatedAt:
          DateTime.tryParse(
            (json['updated_at'] ?? json['updatedAt'] ?? '').toString(),
          ) ??
          now,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name_ar': nameAr,
      'name_en': nameEn,
      'parent_id': parentId,
      'account_type': accountType.code,
      'normal_balance': normalBalance.code,
      'is_posting': isPosting,
      'level': level,
      'is_active': isActive,
      'current_balance': currentBalance,
      'has_transactions': hasTransactions,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
