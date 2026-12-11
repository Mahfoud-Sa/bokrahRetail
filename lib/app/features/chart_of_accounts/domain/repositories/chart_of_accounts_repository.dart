import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';

/// Abstract contract for Chart of Accounts persistence and domain operations.
abstract class ChartOfAccountsRepository {
  Future<List<AccountEntity>> getAllAccounts();

  Future<String> suggestNextCode({String? parentId});

  Future<AccountEntity> createAccount({
    required String? parentId,
    required String? code,
    required String nameAr,
    required String nameEn,
    required AccountType? accountType,
    required bool isPosting,
  });

  Future<AccountEntity> updateAccount({
    required String id,
    required String code,
    required String nameAr,
    required String nameEn,
    required bool isPosting,
    required bool isActive,
  });

  Future<void> deleteAccount(String id);

  Future<AccountEntity> toggleAccountActive(String id, bool isActive);

  Future<void> reparentAccount({
    required String id,
    required String newParentId,
  });

  Future<void> resetToDefaultSeed();
}
