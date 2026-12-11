import 'package:equatable/equatable.dart';

/// Root accounting classification in the Chart of Accounts.
enum AccountType {
  asset,
  liability,
  equity,
  revenue,
  expense;

  /// Accounting equation normal balance for this root category.
  ///
  /// Assets & Expenses -> [NormalBalance.debit].
  /// Liabilities, Equity & Revenues -> [NormalBalance.credit].
  NormalBalance get defaultNormalBalance {
    switch (this) {
      case AccountType.asset:
      case AccountType.expense:
        return NormalBalance.debit;
      case AccountType.liability:
      case AccountType.equity:
      case AccountType.revenue:
        return NormalBalance.credit;
    }
  }

  /// Numeric code matching the SQL Server `AccountType` column (1..5).
  int get code => index + 1;

  static AccountType fromCode(int value) {
    if (value >= 1 && value <= AccountType.values.length) {
      return AccountType.values[value - 1];
    }
    return AccountType.asset;
  }

  static AccountType fromName(String value) {
    final normalized = value.trim().toLowerCase();
    return AccountType.values.firstWhere(
      (e) => e.name == normalized,
      orElse: () => AccountType.asset,
    );
  }
}

/// Normal balance side of an account.
enum NormalBalance {
  debit,
  credit;

  /// Numeric code matching the SQL Server `NormalBalance` column (1..2).
  int get code => index + 1;

  static NormalBalance fromCode(int value) {
    return value == 2 ? NormalBalance.credit : NormalBalance.debit;
  }

  static NormalBalance fromName(String value) {
    return value.trim().toLowerCase() == 'credit'
        ? NormalBalance.credit
        : NormalBalance.debit;
  }
}

/// Immutable domain entity representing a single node in the Chart of Accounts.
class AccountEntity extends Equatable {
  final String id;
  final String code;
  final String nameAr;
  final String nameEn;
  final String? parentId;
  final AccountType accountType;
  final NormalBalance normalBalance;

  /// `true` = Posting/Leaf account (can receive direct journal entries).
  /// `false` = Header/Group account (structural rollup only; no direct entries).
  final bool isPosting;

  /// 1-based depth in the hierarchy (root categories have level 1).
  final int level;
  final bool isActive;
  final double currentBalance;

  /// Indicates whether one or more journal entry lines reference this account.
  final bool hasTransactions;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AccountEntity({
    required this.id,
    required this.code,
    required this.nameAr,
    required this.nameEn,
    this.parentId,
    required this.accountType,
    required this.normalBalance,
    required this.isPosting,
    required this.level,
    this.isActive = true,
    this.currentBalance = 0.0,
    this.hasTransactions = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Returns the localized primary display name.
  String localizedName(bool isArabic) {
    if (isArabic) {
      return nameAr.trim().isNotEmpty ? nameAr : nameEn;
    }
    return nameEn.trim().isNotEmpty ? nameEn : nameAr;
  }

  /// Returns the secondary (other-language) name when distinct.
  String? secondaryName(bool isArabic) {
    final secondary = isArabic ? nameEn.trim() : nameAr.trim();
    final primary = localizedName(isArabic).trim();
    if (secondary.isEmpty || secondary == primary) return null;
    return secondary;
  }

  bool get isRoot => parentId == null;

  bool get isHeader => !isPosting;

  AccountEntity copyWith({
    String? id,
    String? code,
    String? nameAr,
    String? nameEn,
    String? parentId,
    bool clearParentId = false,
    AccountType? accountType,
    NormalBalance? normalBalance,
    bool? isPosting,
    int? level,
    bool? isActive,
    double? currentBalance,
    bool? hasTransactions,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AccountEntity(
      id: id ?? this.id,
      code: code ?? this.code,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      parentId: clearParentId ? null : (parentId ?? this.parentId),
      accountType: accountType ?? this.accountType,
      normalBalance: normalBalance ?? this.normalBalance,
      isPosting: isPosting ?? this.isPosting,
      level: level ?? this.level,
      isActive: isActive ?? this.isActive,
      currentBalance: currentBalance ?? this.currentBalance,
      hasTransactions: hasTransactions ?? this.hasTransactions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    code,
    nameAr,
    nameEn,
    parentId,
    accountType,
    normalBalance,
    isPosting,
    level,
    isActive,
    currentBalance,
    hasTransactions,
    createdAt,
    updatedAt,
  ];
}

/// Tree representation of an [AccountEntity] with nested children and computed
/// rollup balance (for Header accounts, equals the sum of descendant balances).
class AccountTreeNode extends Equatable {
  final AccountEntity account;
  final List<AccountTreeNode> children;
  final double rollupBalance;

  const AccountTreeNode({
    required this.account,
    required this.children,
    required this.rollupBalance,
  });

  bool get hasChildren => children.isNotEmpty;

  @override
  List<Object?> get props => [account, children, rollupBalance];
}
