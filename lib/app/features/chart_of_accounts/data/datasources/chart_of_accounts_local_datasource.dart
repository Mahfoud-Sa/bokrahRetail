import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/data/datasources/chart_of_accounts_seed.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/data/models/account_model.dart';

abstract class ChartOfAccountsLocalDataSource {
  Future<List<AccountModel>> getAllAccounts();
  Future<void> saveAllAccounts(List<AccountModel> accounts);
  Future<List<AccountModel>> resetToDefaultSeed();
}

class ChartOfAccountsLocalDataSourceImpl
    implements ChartOfAccountsLocalDataSource {
  static const String _storageKey = 'chart_of_accounts_v1';

  final SharedPreferences _prefs;

  const ChartOfAccountsLocalDataSourceImpl({required SharedPreferences prefs})
    : _prefs = prefs;

  @override
  Future<List<AccountModel>> getAllAccounts() async {
    final raw = _prefs.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) {
      final seeded = ChartOfAccountsSeed.defaultAccounts();
      await saveAllAccounts(seeded);
      return seeded;
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final accounts = decoded
          .whereType<Map<String, dynamic>>()
          .map(AccountModel.fromJson)
          .toList();
      if (accounts.isEmpty) {
        final seeded = ChartOfAccountsSeed.defaultAccounts();
        await saveAllAccounts(seeded);
        return seeded;
      }
      return accounts;
    } catch (_) {
      final seeded = ChartOfAccountsSeed.defaultAccounts();
      await saveAllAccounts(seeded);
      return seeded;
    }
  }

  @override
  Future<void> saveAllAccounts(List<AccountModel> accounts) async {
    final encoded = jsonEncode(accounts.map((a) => a.toJson()).toList());
    await _prefs.setString(_storageKey, encoded);
  }

  @override
  Future<List<AccountModel>> resetToDefaultSeed() async {
    final seeded = ChartOfAccountsSeed.defaultAccounts();
    await saveAllAccounts(seeded);
    return seeded;
  }
}
