import 'package:bokrah_retailer/app/features/chart_of_accounts/domain/entities/account_entity.dart';

/// Pure domain service for hierarchical Chart of Accounts operations:
/// - O(n) tree assembly with rollup balances
/// - Sequential auto-code generation
/// - Ancestor-preserving search & type filtering
/// - Cycle detection and subtree level/type recalculation
class AccountTreeEngine {
  const AccountTreeEngine._();

  /// Builds a forest of [AccountTreeNode]s sorted by account code at each level
  /// and computes rollup balances bottom-up for Header accounts.
  static List<AccountTreeNode> buildTree(List<AccountEntity> flatAccounts) {
    final byId = <String, AccountEntity>{for (final a in flatAccounts) a.id: a};
    final childrenByParent = <String?, List<AccountEntity>>{};

    for (final account in flatAccounts) {
      final parentKey =
          (account.parentId != null && byId.containsKey(account.parentId))
          ? account.parentId
          : null;
      childrenByParent
          .putIfAbsent(parentKey, () => <AccountEntity>[])
          .add(account);
    }

    for (final list in childrenByParent.values) {
      list.sort((a, b) => compareAccountCodes(a.code, b.code));
    }

    AccountTreeNode buildNode(AccountEntity account, Set<String> visited) {
      if (!visited.add(account.id)) {
        return AccountTreeNode(
          account: account,
          children: const [],
          rollupBalance: account.currentBalance,
        );
      }

      final rawChildren = childrenByParent[account.id] ?? const [];
      final childNodes = rawChildren
          .map((child) => buildNode(child, visited))
          .toList(growable: false);

      final rollup = account.isPosting
          ? account.currentBalance
          : childNodes.fold<double>(
              account.currentBalance,
              (sum, node) => sum + node.rollupBalance,
            );

      return AccountTreeNode(
        account: account,
        children: childNodes,
        rollupBalance: rollup,
      );
    }

    final roots = childrenByParent[null] ?? const [];
    final visited = <String>{};
    return roots
        .map((root) => buildNode(root, visited))
        .toList(growable: false);
  }

  /// Filters [roots] by [query] (matching code, Arabic name, or English name),
  /// optional [typeFilter], and [showInactive].
  ///
  /// Preserves ancestor nodes whenever any descendant matches so the tree
  /// context remains intact.
  static List<AccountTreeNode> filterTree(
    List<AccountTreeNode> roots, {
    String query = '',
    AccountType? typeFilter,
    bool showInactive = true,
  }) {
    final normalizedQuery = query.trim().toLowerCase();

    AccountTreeNode? filterNode(AccountTreeNode node) {
      final account = node.account;
      if (!showInactive && !account.isActive) {
        return null;
      }
      if (typeFilter != null && account.accountType != typeFilter) {
        return null;
      }

      final filteredChildren = node.children
          .map(filterNode)
          .whereType<AccountTreeNode>()
          .toList(growable: false);

      final matchesSelf =
          normalizedQuery.isEmpty ||
          account.code.toLowerCase().contains(normalizedQuery) ||
          account.nameAr.toLowerCase().contains(normalizedQuery) ||
          account.nameEn.toLowerCase().contains(normalizedQuery);

      if (matchesSelf || filteredChildren.isNotEmpty) {
        return AccountTreeNode(
          account: account,
          children: filteredChildren,
          rollupBalance: node.rollupBalance,
        );
      }

      return null;
    }

    return roots
        .map(filterNode)
        .whereType<AccountTreeNode>()
        .toList(growable: false);
  }

  /// Suggests the next sequential account code under [parentId].
  ///
  /// Rules:
  /// - Root (`parentId == null`): `1000`, `2000`, `3000`...
  /// - Level 1 root ending in `000` (e.g. `1000`): `1100`, `1200`, `1300`...
  /// - Header ending in `00` (e.g. `1100`): `1101`, `1102`, `1103`...
  /// - Deeper nesting (e.g. `1102`): `110201`, `110202`, `110203`...
  /// Always skips any code already taken in [allAccounts].
  static String suggestNextCode(
    List<AccountEntity> allAccounts, {
    String? parentId,
  }) {
    final existingCodes = allAccounts
        .map((a) => a.code.trim().toLowerCase())
        .toSet();
    final siblings = allAccounts
        .where((a) => a.parentId == parentId)
        .toList(growable: false);

    if (parentId == null) {
      var maxRoot = 0;
      for (final s in siblings) {
        final parsed = int.tryParse(s.code.trim());
        if (parsed != null && parsed > maxRoot) {
          maxRoot = parsed;
        }
      }
      var candidate = maxRoot == 0 ? 1000 : ((maxRoot ~/ 1000) + 1) * 1000;
      while (existingCodes.contains(candidate.toString())) {
        candidate += 1000;
      }
      return candidate.toString();
    }

    final parent = allAccounts.cast<AccountEntity?>().firstWhere(
      (a) => a?.id == parentId,
      orElse: () => null,
    );
    if (parent == null) {
      return '1001';
    }

    final parentCode = parent.code.trim();
    final parentNum = int.tryParse(parentCode);

    if (parentNum != null) {
      final numericSiblings = siblings
          .map((s) => int.tryParse(s.code.trim()))
          .whereType<int>()
          .toList();

      // Level 1 root ending in 000 -> step by 100 (1000 -> 1100, 1200)
      if (parent.level == 1 && parentNum % 1000 == 0) {
        var candidate = numericSiblings.isEmpty
            ? parentNum + 100
            : (numericSiblings.reduce((a, b) => a > b ? a : b) + 100);
        while (existingCodes.contains(candidate.toString())) {
          candidate += 100;
        }
        return candidate.toString();
      }

      // Header ending in 00 -> step by 1 (1100 -> 1101, 1102)
      if (parentNum % 100 == 0) {
        var candidate = numericSiblings.isEmpty
            ? parentNum + 1
            : (numericSiblings.reduce((a, b) => a > b ? a : b) + 1);
        while (existingCodes.contains(candidate.toString())) {
          candidate += 1;
        }
        return candidate.toString();
      }
    }

    // Deeper nesting -> append 2-digit zero-padded sequence (1102 -> 110201)
    var maxSuffix = 0;
    for (final s in siblings) {
      final code = s.code.trim();
      if (code.startsWith(parentCode) && code.length > parentCode.length) {
        final suffix = int.tryParse(code.substring(parentCode.length));
        if (suffix != null && suffix > maxSuffix) {
          maxSuffix = suffix;
        }
      }
    }

    var nextSuffix = maxSuffix + 1;
    var candidate = '$parentCode${nextSuffix.toString().padLeft(2, '0')}';
    while (existingCodes.contains(candidate.toLowerCase())) {
      nextSuffix += 1;
      candidate = '$parentCode${nextSuffix.toString().padLeft(2, '0')}';
    }
    return candidate;
  }

  /// Returns `true` if [candidateDescendantId] is [ancestorId] or any
  /// descendant of [ancestorId] inside [allAccounts].
  static bool isSelfOrDescendant(
    List<AccountEntity> allAccounts, {
    required String ancestorId,
    required String candidateDescendantId,
  }) {
    if (ancestorId == candidateDescendantId) return true;
    final byId = <String, AccountEntity>{for (final a in allAccounts) a.id: a};

    var current = byId[candidateDescendantId];
    final visited = <String>{};
    while (current != null && current.parentId != null) {
      if (!visited.add(current.id)) break;
      if (current.parentId == ancestorId) return true;
      current = byId[current.parentId];
    }
    return false;
  }

  /// Collects all descendant IDs of [accountId] (including [accountId] itself).
  static Set<String> collectSubtreeIds(
    List<AccountEntity> allAccounts,
    String accountId,
  ) {
    final childrenMap = <String?, List<String>>{};
    for (final a in allAccounts) {
      childrenMap.putIfAbsent(a.parentId, () => <String>[]).add(a.id);
    }

    final result = <String>{};
    final queue = <String>[accountId];
    while (queue.isNotEmpty) {
      final current = queue.removeLast();
      if (result.add(current)) {
        final children = childrenMap[current];
        if (children != null) {
          queue.addAll(children);
        }
      }
    }
    return result;
  }

  /// Returns all valid Header accounts that [accountId] can safely be moved under.
  static List<AccountEntity> validReparentTargets(
    List<AccountEntity> allAccounts,
    String accountId,
  ) {
    final excluded = collectSubtreeIds(allAccounts, accountId);
    final targets = allAccounts
        .where((a) => a.isHeader && a.isActive && !excluded.contains(a.id))
        .toList();
    targets.sort((a, b) => compareAccountCodes(a.code, b.code));
    return targets;
  }

  /// Lexicographical code comparison that orders `1100` before `1101` and
  /// `1102` before `110201` naturally.
  static int compareAccountCodes(String a, String b) {
    return a.trim().compareTo(b.trim());
  }
}
