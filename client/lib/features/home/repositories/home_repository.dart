import 'dart:io';

import 'package:client/features/home/repositories/home_remote_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/rooms_model.dart';

abstract class HomeRepository {
  Future<List<RoomModel>> getAllRooms();
  Future<List<RoomModel>> getRecentRooms({int limit});
  Future<RoomModel> getRoomById(String id);
  Future<RoomModel> createRoom({
    required String title,
    required String description,
    required String city,
    required String price,
    required File photo1,
    File? photo2,
    File? photo3,
    File? video,
    required String authToken,
  });
}

class HomeRepositoryImpl implements HomeRepository {
  final HomeRemoteDataSource remote;

  HomeRepositoryImpl({required this.remote});

  @override
  Future<List<RoomModel>> getAllRooms() {
    return remote.fetchAllRooms();
  }

  @override
  Future<List<RoomModel>> getRecentRooms({int limit = 10}) async {
    final all = await remote.fetchAllRooms();
    all.removeWhere((r) => r.createdAt == null);
    all.sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
    return all.take(limit).toList();
  }

  @override
  Future<RoomModel> getRoomById(String id) {
    return remote.fetchRoomById(id);
  }

  @override
  Future<RoomModel> createRoom({
    required String title,
    required String description,
    required String city,
    required String price,
    required File photo1,
    File? photo2,
    File? photo3,
    File? video,
    required String authToken,
  }) {
    return remote.createRoom(
      title: title,
      description: description,
      city: city,
      price: price,
      photo1: photo1,
      photo2: photo2,
      photo3: photo3,
      video: video,
      authToken: authToken,
    );
  }
}
