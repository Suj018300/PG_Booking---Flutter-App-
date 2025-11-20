import 'dart:convert';
import 'dart:io';
import 'package:client/core/constants/server_constants.dart';
import 'package:http/http.dart' as http;

import '../../../core/utils.dart';
import '../models/rooms_model.dart';

class HomeRemoteDataSource {
  final http.Client client;

  HomeRemoteDataSource({http.Client? client})
    : client = client ?? http.Client();

  Future<List<RoomModel>> fetchAllRooms() async {
    final url = Uri.parse('${ServerConstants.serverURL}/rooms/');
    final res = await client.get(url);

    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((e) => RoomModel.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load rooms');
    }
  }

  Future<RoomModel> fetchRoomById(String roomId) async {
    final url = Uri.parse('${ServerConstants.serverURL}/rooms/$roomId');
    final res = await client.get(url);

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return RoomModel.fromJson(data);
    } else {
      throw Exception('Room not found');
    }
  }

  Future<RoomModel> createRoom({
    required String title,
    required String description,
    required String city,
    required String price,
    required File photo1,
    File? photo2,
    File? photo3,
    File? video,
    required String authToken, // x-auth-token
  }) async {
    final uri = Uri.parse('${ServerConstants.serverURL}/rooms/create');
    final request = http.MultipartRequest('POST', uri);

    // headers
    request.headers['x-auth-token'] = authToken;

    // fields
    request.fields['title'] = title;
    request.fields['description'] = description;
    request.fields['city'] = city;
    request.fields['price'] = price;

    // files
    request.files.add(
      await http.MultipartFile.fromPath('photo_1', photo1.path),
    );
    if (photo2 != null) {
      request.files.add(
        await http.MultipartFile.fromPath('photo_2', photo2.path),
      );
    }
    if (photo3 != null) {
      request.files.add(
        await http.MultipartFile.fromPath('photo_3', photo3.path),
      );
    }
    if (video != null) {
      request.files.add(await http.MultipartFile.fromPath('video', video.path));
    }

    final streamed = await client.send(request);
    final res = await http.Response.fromStream(streamed);

    if (res.statusCode == 201 || res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return RoomModel.fromJson(data);
    } else {
      String message = 'Failed to create room (${res.statusCode})';
      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['detail'] != null)
          message = body['detail'].toString();
      } catch (_) {}
      throw Exception(message);
    }
  }
}
