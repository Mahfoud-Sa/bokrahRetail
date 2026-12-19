import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';

/// Pure domain engine for chained, human-friendly item units.
///
/// Users only specify direct real-world relationships:
/// - `متر = 1` (base)
/// - `لفة = 360 متر`
/// - `كرتون = 12 لفة`
///
/// [UnitEngine] automatically resolves transitive factors to the base unit
/// (`كرتون = 4320 متر`), cascades updates when an intermediate unit changes,
/// accepts same-name units with different sizes (e.g. two `لفة` units of 305m
/// and 500m), and generates clear disambiguated display labels.
class UnitEngine {
  const UnitEngine._();

  /// Formats a numeric factor/quantity cleanly (e.g. `360.0` -> `'360'`,
  /// `1.5` -> `'1.5'`).
  static String formatNumber(double value) {
    final rounded = roundUnitValue(value);
    return rounded == rounded.roundToDouble()
        ? rounded.toInt().toString()
        : rounded.toString();
  }

  /// Ensures every unit has a stable ID (using negative draft IDs when unsaved),
  /// exactly one base unit exists, and every chained unit's [UnitEntity.factor]
  /// is accurately resolved to the base unit.
  static List<UnitEntity> resolveChain(List<UnitEntity> rawUnits) {
    if (rawUnits.isEmpty) return const [];

    // 1. Ensure stable IDs for in-memory chain references.
    final usedIds = <int>{};
    for (final u in rawUnits) {
      if (u.id != null) usedIds.add(u.id!);
    }
    var nextDraftId = -1;
    final withIds = rawUnits.map((u) {
      if (u.id != null) return u;
      while (usedIds.contains(nextDraftId)) {
        nextDraftId -= 1;
      }
      final assigned = nextDraftId;
      usedIds.add(assigned);
      return u.copyWith(id: assigned);
    }).toList();

    // 2. Ensure exactly one base unit.
    var baseIndex = withIds.indexWhere((u) => u.isItemBaseUnit);
    if (baseIndex == -1) {
      baseIndex = withIds.indexWhere((u) => roundUnitValue(u.factor) == 1.0);
    }
    if (baseIndex == -1) baseIndex = 0;

    final byId = <int, UnitEntity>{for (final u in withIds) u.id!: u};
    final baseId = withIds[baseIndex].id!;

    // 3. Resolve transitive factor to base with cycle protection.
    final memoFactor = <int, double>{baseId: 1.0};

    double resolveFactor(int id, Set<int> visiting) {
      if (memoFactor.containsKey(id)) return memoFactor[id]!;
      final unit = byId[id];
      if (unit == null) return 1.0;

      final parentId = unit.parentUnitId;
      final parentQty = unit.parentQuantity;
      if (parentId == null ||
          parentQty == null ||
          parentQty <= 0 ||
          !byId.containsKey(parentId) ||
          visiting.contains(parentId)) {
        final fallback = unit.factor > 0 ? roundUnitValue(unit.factor) : 1.0;
        memoFactor[id] = fallback;
        return fallback;
      }

      visiting.add(id);
      final parentFactor = resolveFactor(parentId, visiting);
      visiting.remove(id);

      final resolved = roundUnitValue(parentQty * parentFactor);
      memoFactor[id] = resolved;
      return resolved;
    }

    return List<UnitEntity>.generate(withIds.length, (i) {
      final u = withIds[i];
      if (i == baseIndex) {
        return u.copyWith(
          isItemBaseUnit: true,
          factor: 1.0,
          clearParentUnitId: true,
          clearParentQuantity: true,
        );
      }

      final hasValidParent =
          u.parentUnitId != null &&
          u.parentUnitId != u.id &&
          byId.containsKey(u.parentUnitId) &&
          u.parentQuantity != null &&
          u.parentQuantity! > 0;

      final resolvedFactor = resolveFactor(u.id!, <int>{});
      return u.copyWith(
        isItemBaseUnit: false,
        factor: resolvedFactor,
        parentUnitId: hasValidParent ? u.parentUnitId : baseId,
        parentQuantity: hasValidParent
            ? roundUnitValue(u.parentQuantity!)
            : resolvedFactor,
      );
    });
  }

  /// Returns `true` if another unit in [units] already has the exact same
  /// normalized [name] AND the exact same resolved [factor].
  ///
  /// Same-name units with *different* sizes (e.g. `لفة = 305 م` and
  /// `لفة = 500 م`) return `false` and are allowed.
  static bool isExactDuplicate(
    List<UnitEntity> units, {
    required String name,
    required double resolvedFactor,
    int? excludeUnitId,
  }) {
    final normalized = normalizeUnitName(name);
    if (normalized.isEmpty) return false;
    final targetFactor = roundUnitValue(resolvedFactor);
    return units.any(
      (u) =>
          (excludeUnitId == null || u.id != excludeUnitId) &&
          normalizeUnitName(u.name) == normalized &&
          roundUnitValue(u.factor) == targetFactor,
    );
  }

  /// Computes the resolved factor to base for a candidate unit defined as
  /// [quantityInParent] of [parentUnitId].
  static double previewFactorToBase(
    List<UnitEntity> currentUnits, {
    required double quantityInParent,
    int? parentUnitId,
  }) {
    if (currentUnits.isEmpty) return 1.0;
    final resolved = resolveChain(currentUnits);
    final parent = parentUnitId != null
        ? resolved.where((u) => u.id == parentUnitId).firstOrNull
        : resolved.where((u) => u.isItemBaseUnit).firstOrNull;
    final parentFactor = parent?.factor ?? 1.0;
    return roundUnitValue(quantityInParent * parentFactor);
  }

  /// Adds a new unit to [currentUnits] and resolves the full chain.
  ///
  /// - If [currentUnits] is empty, the new unit becomes the base unit (`1`).
  /// - Otherwise it is linked to [parentUnitId] (defaulting to the base unit)
  ///   with [quantityInParent], and its factor to base is calculated
  ///   automatically.
  /// - Allows multiple units with the same [name] as long as they have
  ///   different sizes (e.g. `لفة = 305 م` and `لفة = 500 م`).
  static List<UnitEntity> addUnit({
    required List<UnitEntity> currentUnits,
    required String name,
    required double quantityInParent,
    int? parentUnitId,
    String? generalName,
    String symbol = '',
    int? measurementId,
    int? sourceUnitId,
    int itemId = 0,
  }) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Unit name cannot be empty.');
    }
    if (quantityInParent <= 0) {
      throw ArgumentError('Quantity must be greater than zero.');
    }

    final resolved = resolveChain(currentUnits);
    final isFirst = resolved.isEmpty;

    final baseUnit = resolved.where((u) => u.isItemBaseUnit).firstOrNull;
    final effectiveParent = isFirst
        ? null
        : (parentUnitId != null
              ? resolved.where((u) => u.id == parentUnitId).firstOrNull ??
                    baseUnit
              : baseUnit);

    final computedFactor = isFirst
        ? 1.0
        : roundUnitValue(quantityInParent * (effectiveParent?.factor ?? 1.0));

    if (isExactDuplicate(
      resolved,
      name: trimmedName,
      resolvedFactor: computedFactor,
    )) {
      return resolved;
    }

    final trimmedGeneral = generalName?.trim();
    final newUnit = UnitEntity(
      name: trimmedName,
      symbol: symbol.trim(),
      measurementId: measurementId ?? effectiveParent?.measurementId,
      factor: computedFactor,
      itemId: itemId,
      isItemBaseUnit: isFirst,
      sourceUnitId: sourceUnitId,
      parentUnitId: effectiveParent?.id,
      parentQuantity: isFirst ? null : roundUnitValue(quantityInParent),
      generalName: (trimmedGeneral == null || trimmedGeneral.isEmpty)
          ? null
          : trimmedGeneral,
    );

    return resolveChain([...resolved, newUnit]);
  }

  /// Updates a unit's [parentQuantity] and automatically recalculates all
  /// descendant units in the chain (e.g. updating `لفة` from `360 م` to `305 م`
  /// automatically updates `كرتون = 12 لفة` from `4320 م` to `3660 م`).
  static List<UnitEntity> updateQuantity(
    List<UnitEntity> units, {
    required int unitId,
    required double newQuantityInParent,
  }) {
    if (newQuantityInParent <= 0) {
      throw ArgumentError('Quantity must be greater than zero.');
    }
    final resolved = resolveChain(units);
    final updated = resolved.map((u) {
      if (u.id != unitId || u.isItemBaseUnit) return u;
      return u.copyWith(parentQuantity: roundUnitValue(newQuantityInParent));
    }).toList();
    return resolveChain(updated);
  }

  /// Updates a unit's optional [generalName] (e.g. `لفة كبيرة` / `لفة صغيرة`).
  static List<UnitEntity> updateGeneralName(
    List<UnitEntity> units, {
    required int unitId,
    String? generalName,
  }) {
    final trimmed = generalName?.trim();
    final resolved = resolveChain(units);
    return resolved.map((u) {
      if (u.id != unitId) return u;
      return (trimmed == null || trimmed.isEmpty)
          ? u.copyWith(clearGeneralName: true)
          : u.copyWith(generalName: trimmed);
    }).toList();
  }

  /// Removes a non-base unit. Any child units that depended on the removed unit
  /// are automatically re-attached to the base unit using their resolved factor
  /// so no unit data or conversions are lost.
  static List<UnitEntity> removeUnit(List<UnitEntity> units, int unitId) {
    final resolved = resolveChain(units);
    final target = resolved.where((u) => u.id == unitId).firstOrNull;
    if (target == null || target.isItemBaseUnit) return resolved;

    final base = resolved.where((u) => u.isItemBaseUnit).firstOrNull;
    final remaining = resolved.where((u) => u.id != unitId).map((u) {
      if (u.parentUnitId == unitId && base != null) {
        return u.copyWith(parentUnitId: base.id, parentQuantity: u.factor);
      }
      return u;
    }).toList();

    return resolveChain(remaining);
  }

  /// Promotes [unitId] to become the item's base unit (`factor = 1.0`) and
  /// recalculates all sibling factors relative to it.
  static List<UnitEntity> setBaseUnit(List<UnitEntity> units, int unitId) {
    final resolved = resolveChain(units);
    final target = resolved.where((u) => u.id == unitId).firstOrNull;
    if (target == null || target.isItemBaseUnit || target.factor <= 0) {
      return resolved;
    }

    final pivotFactor = target.factor;
    final recalculated = resolved.map((u) {
      if (u.id == unitId) {
        return u.copyWith(
          isItemBaseUnit: true,
          factor: 1.0,
          clearParentUnitId: true,
          clearParentQuantity: true,
        );
      }
      final newFactor = roundUnitValue(u.factor / pivotFactor);
      return u.copyWith(
        isItemBaseUnit: false,
        factor: newFactor,
        parentUnitId: unitId,
        parentQuantity: newFactor,
      );
    }).toList();

    return resolveChain(recalculated);
  }

  /// Returns `true` when 2 or more units in [allUnits] share the same
  /// normalized [UnitEntity.name] (e.g. two `لفة` units).
  static bool hasSharedName(UnitEntity unit, List<UnitEntity> allUnits) {
    final normalized = normalizeUnitName(unit.name);
    var count = 0;
    for (final u in allUnits) {
      if (normalizeUnitName(u.name) == normalized) {
        count += 1;
        if (count > 1) return true;
      }
    }
    return false;
  }

  /// Returns a clear, automatic display label for [unit].
  ///
  /// - If [UnitEntity.generalName] is set, returns it directly.
  /// - If another unit shares the same [UnitEntity.name], automatically appends
  ///   the distinguishing quantity/parent (e.g. `لفة (305 متر)` vs `لفة (500 متر)`).
  /// - Otherwise returns [UnitEntity.name].
  static String smartDisplayName(UnitEntity unit, List<UnitEntity> allUnits) {
    final custom = unit.generalName?.trim();
    if (custom != null && custom.isNotEmpty) {
      return custom;
    }
    if (!hasSharedName(unit, allUnits) || unit.isItemBaseUnit) {
      return unit.name;
    }

    final base = allUnits.where((u) => u.isItemBaseUnit).firstOrNull;
    final parent = unit.parentUnitId != null
        ? allUnits.where((u) => u.id == unit.parentUnitId).firstOrNull
        : base;

    if (parent != null && unit.parentQuantity != null) {
      return '${unit.name} (${formatNumber(unit.parentQuantity!)} ${parent.name})';
    }
    if (base != null) {
      return '${unit.name} (${formatNumber(unit.factor)} ${base.name})';
    }
    return '${unit.name} (${formatNumber(unit.factor)})';
  }

  /// Builds a concise, readable conversion equation for [unit]:
  /// - Direct child: `1 لفة = 360 متر`
  /// - Chained child: `1 كرتون = 12 لفة = 4320 متر`
  static String conversionEquation(UnitEntity unit, List<UnitEntity> allUnits) {
    final base = allUnits.where((u) => u.isItemBaseUnit).firstOrNull;
    if (unit.isItemBaseUnit || base == null) {
      return '1 ${unit.name}';
    }

    final parent = unit.parentUnitId != null
        ? allUnits.where((u) => u.id == unit.parentUnitId).firstOrNull
        : base;
    final unitLabel = smartDisplayName(unit, allUnits);

    if (parent != null && parent.id != base.id && unit.parentQuantity != null) {
      final parentLabel = smartDisplayName(parent, allUnits);
      return '1 $unitLabel = ${formatNumber(unit.parentQuantity!)} $parentLabel = ${formatNumber(unit.factor)} ${base.name}';
    }

    return '1 $unitLabel = ${formatNumber(unit.factor)} ${base.name}';
  }
}
