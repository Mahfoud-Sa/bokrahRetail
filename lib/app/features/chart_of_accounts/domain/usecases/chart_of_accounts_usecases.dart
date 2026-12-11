import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/repositories/chart_of_accounts_repository.dart';

class GetAllAccountsUseCase {
  final ChartOfAccountsRepository _repository;

  const GetAllAccountsUseCase(this._repository);

  Future<List<AccountEntity>> call() => _repository.getAllAccounts();
}

class SuggestNextAccountCodeUseCase {
  final ChartOfAccountsRepository _repository;

  const SuggestNextAccountCodeUseCase(this._repository);

  Future<String> call({String? parentId}) =>
      _repository.suggestNextCode(parentId: parentId);
}

class CreateAccountUseCase {
  final ChartOfAccountsRepository _repository;

  const CreateAccountUseCase(this._repository);

  Future<AccountEntity> call({
    required String? parentId,
    String? code,
    required String nameAr,
    required String nameEn,
    AccountType? accountType,
    required bool isPosting,
  }) => _repository.createAccount(
    parentId: parentId,
    code: code,
    nameAr: nameAr,
    nameEn: nameEn,
    accountType: accountType,
    isPosting: isPosting,
  );
}

class UpdateAccountUseCase {
  final ChartOfAccountsRepository _repository;

  const UpdateAccountUseCase(this._repository);

  Future<AccountEntity> call({
    required String id,
    required String code,
    required String nameAr,
    required String nameEn,
    required bool isPosting,
    required bool isActive,
  }) => _repository.updateAccount(
    id: id,
    code: code,
    nameAr: nameAr,
    nameEn: nameEn,
    isPosting: isPosting,
    isActive: isActive,
  );
}

class DeleteAccountUseCase {
  final ChartOfAccountsRepository _repository;

  const DeleteAccountUseCase(this._repository);

  Future<void> call(String id) => _repository.deleteAccount(id);
}

class ToggleAccountActiveUseCase {
  final ChartOfAccountsRepository _repository;

  const ToggleAccountActiveUseCase(this._repository);

  Future<AccountEntity> call(String id, bool isActive) =>
      _repository.toggleAccountActive(id, isActive);
}

class ReparentAccountUseCase {
  final ChartOfAccountsRepository _repository;

  const ReparentAccountUseCase(this._repository);

  Future<void> call({required String id, required String newParentId}) =>
      _repository.reparentAccount(id: id, newParentId: newParentId);
}
