import 'dart:io';

import 'package:client/core/constants/server_constants.dart';
import 'package:dio/dio.dart';

import '../models/rooms_model.dart';

class UploadRepositoryDio {
  final Dio _dio;

  UploadRepositoryDio({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: ServerConstants.serverURL,
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 20),
            ),
          );

  Future<RoomModel> uploadRoom({
    required String token,
    required String title,
    required String address,
    required String city,
    required double price,
    required int capacity,
    String? description,
    String? totalArea,
    required File photo1,
    File? photo2,
    File? photo3,
    File? video,
    void Function(int sentBytes, int totalBytes)? onProgress,
  }) async {
    const String path = '/rooms/upload';

    final formData = FormData();

    // Fields
    formData.fields.add(MapEntry('title', title));
    formData.fields.add(MapEntry('address', address));
    formData.fields.add(MapEntry('city', city));
    formData.fields.add(MapEntry('price', price.toString()));
    formData.fields.add(MapEntry('capacity', capacity.toString()));
    if (description != null) {
      formData.fields.add(MapEntry('description', description));
    }
    if (totalArea != null) {
      formData.fields.add(MapEntry('total_area', totalArea));
    }

    // Files
    formData.files.add(
      MapEntry(
        'photo_1',
        await MultipartFile.fromFile(
          photo1.path,
          filename: photo1.path.split('/').last,
        ),
      ),
    );
    if (photo2 != null) {
      formData.files.add(
        MapEntry(
          'photo_2',
          await MultipartFile.fromFile(
            photo2.path,
            filename: photo2.path.split('/').last,
          ),
        ),
      );
    }
    if (photo3 != null) {
      formData.files.add(
        MapEntry(
          'photo_3',
          await MultipartFile.fromFile(
            photo3.path,
            filename: photo3.path.split('/').last,
          ),
        ),
      );
    }
    if (video != null) {
      formData.files.add(
        MapEntry(
          'video',
          await MultipartFile.fromFile(
            video.path,
            filename: video.path.split('/').last,
          ),
        ),
      );
    }

    try {
      final response = await _dio.post(
        path,
        data: formData,
        options: Options(
          headers: {'x-auth-token': token},
          contentType: 'multipart/form-data',
        ),
        onSendProgress: onProgress,
      );

      final data = response.data;
      if (data == null) throw Exception('Empty response');

      if (data is Map<String, dynamic>) {
        return RoomModel.fromJson(data);
      } else {
        throw Exception('Unexpected response format');
      }
    } on DioException catch (e) {
      String msg = 'Upload failed';
      if (e.response != null) {
        try {
          final r = e.response!;
          if (r.data is Map && r.data['detail'] != null) {
            msg = r.data['detail'].toString();
          } else {
            msg = r.data.toString();
          }
        } catch (_) {
          msg = e.message ?? 'Upload failed with unknown error';
        }
      }
      throw Exception(msg);
    }
  }
}
