import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/usecases/warehouse_usecases.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/cubits/warehouse_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WarehouseCubit extends Cubit<WarehouseState> {
  final GetAllWarehousesUseCase getAllWarehousesUseCase;
  final SaveWarehouseUseCase saveWarehouseUseCase;
  final UpdateWarehouseUseCase updateWarehouseUseCase;
  final DeleteWarehouseUseCase deleteWarehouseUseCase;
  final SetDefaultWarehouseUseCase setDefaultWarehouseUseCase;

  WarehouseCubit({
    required this.getAllWarehousesUseCase,
    required this.saveWarehouseUseCase,
    required this.updateWarehouseUseCase,
    required this.deleteWarehouseUseCase,
    required this.setDefaultWarehouseUseCase,
  }) : super(const WarehouseInitial());

  Future<void> loadWarehouses() async {
    emit(const WarehouseLoading());
    try {
      final warehouses = await getAllWarehousesUseCase();
      emit(WarehouseLoaded(warehouses));
    } catch (e) {
      emit(WarehouseError(e.toString()));
    }
  }

  Future<bool> addWarehouse(WarehouseEntity warehouse) async {
    try {
      final saved = await saveWarehouseUseCase(warehouse);
      if (saved == null) return false;
      await loadWarehouses();
      return true;
    } catch (e) {
      emit(WarehouseError(e.toString()));
      return false;
    }
  }

  Future<bool> editWarehouse(WarehouseEntity warehouse) async {
    try {
      final updated = await updateWarehouseUseCase(warehouse);
      if (!updated) return false;
      await loadWarehouses();
      return true;
    } catch (e) {
      emit(WarehouseError(e.toString()));
      return false;
    }
  }

  Future<bool> removeWarehouse(int id) async {
    try {
      final deleted = await deleteWarehouseUseCase(id);
      if (!deleted) return false;
      await loadWarehouses();
      return true;
    } catch (e) {
      emit(WarehouseError(e.toString()));
      return false;
    }
  }

  Future<bool> setDefault(int id) async {
    try {
      final updated = await setDefaultWarehouseUseCase(id);
      if (!updated) return false;
      await loadWarehouses();
      return true;
    } catch (e) {
      emit(WarehouseError(e.toString()));
      return false;
    }
  }
}
