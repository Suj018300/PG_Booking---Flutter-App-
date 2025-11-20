import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/home/models/rooms_model.dart';
import '../../features/home/repositories/home_remote_repository.dart';
import '../../features/home/repositories/home_repository.dart';

class RoomsNotifier extends StateNotifier<List<RoomModel>> {
  final HomeRepositoryImpl repository;
  RoomsNotifier({required this.repository}) : super([]);

  Future<void> loadAll() async {
    try {
      final rooms = await repository.getAllRooms();
      state = rooms;
    } catch (e) {
      // keep previous state; consider exposing an error provider if needed
      rethrow;
    }
  }

  void addRoom(RoomModel room) {
    // add to top so recent shows immediately
    state = [room, ...state];
  }

  void removeRoomById(String id) {
    state = state.where((r) => r.id != id).toList();
  }

  void updateRoom(RoomModel updated) {
    state = state.map((r) => r.id == updated.id ? updated : r).toList();
  }
}

final roomsProvider = StateNotifierProvider<RoomsNotifier, List<RoomModel>>((
  ref,
) {
  final repo = HomeRepositoryImpl(remote: HomeRemoteDataSource());
  final notifier = RoomsNotifier(repository: repo);
  // optionally load initial data here or let UI call notifier.loadAll()
  // notifier.loadAll();
  return notifier;
});
