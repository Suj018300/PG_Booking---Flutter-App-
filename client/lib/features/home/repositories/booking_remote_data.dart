import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/constants/server_constants.dart';
import '../models/booking_model.dart';
import '../models/rooms_model.dart';

class BookingRemoteDataSource {
  final http.Client client;
  BookingRemoteDataSource({http.Client? client})
    : client = client ?? http.Client();

  Future<BookingModel> createBooking(String roomId, {String? authToken}) async {
    final url = Uri.parse('${ServerConstants.serverURL}/bookings/$roomId');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (authToken != null && authToken.isNotEmpty) 'x-auth-token': authToken,
    };

    final res = await client.post(url, headers: headers);
    ;

    if (res.statusCode == 201 || res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return BookingModel.fromJson(data);
    } else {
      String msg = 'Failed to create booking (${res.statusCode})';
      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['detail'] != null) {
          msg = body['detail'].toString();
        }
      } catch (_) {}
      throw Exception(msg);
    }
  }

  /// List bookings for the current authenticated user (requires token)
  Future<List<BookingModel>> fetchUserBookings({
    required String authToken,
  }) async {
    final url = Uri.parse('${ServerConstants.serverURL}/bookings/');

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (authToken.isNotEmpty) 'x-auth-token': authToken,
    };

    // debugPrint('GET $url');
    // debugPrint('headers: $headers');

    final res = await client.get(url, headers: headers);

    // debugPrint('fetchUserBookings status: ${res.statusCode}');
    // debugPrint('fetchUserBookings body: ${res.body}');

    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((e) => BookingModel.fromJson(e)).toList();
    } else if (res.statusCode == 401) {
      throw Exception('Unauthorized (401) — check token');
    } else {
      throw Exception('Failed to fetch bookings (${res.statusCode})');
    }
  }

  Future<List<BookingModel>> fetchOwnerBookings({required String token}) async {
    final url = Uri.parse('${ServerConstants.serverURL}/bookings/owner');
    final res = await client.get(
      url,
      headers: {'x-auth-token': token, 'Content-Type': 'application/json'},
    );

    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((e) => BookingModel.fromJson(e)).toList();
    } else {
      String message = 'Failed to load owner bookings (${res.statusCode})';
      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['detail'] != null) {
          message = body['detail'].toString();
        }
      } catch (_) {}
      throw Exception(message);
    }
  }

  /// Approve a booking (owner action). Returns the server message on success.
  Future<String> approveBooking(
    String bookingId, {
    required String token,
  }) async {
    final url = Uri.parse(
      '${ServerConstants.serverURL}/bookings/$bookingId/approve',
    );
    final res = await client.put(
      url,
      headers: {'x-auth-token': token, 'Content-Type': 'application/json'},
    );

    if (res.statusCode == 200 || res.statusCode == 204) {
      try {
        final Map body = res.body.isNotEmpty ? jsonDecode(res.body) as Map : {};
        if (body.containsKey('message')) return body['message'].toString();
      } catch (_) {}
      return 'Booking approved';
    } else {
      String message = 'Failed to approve booking (${res.statusCode})';
      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['detail'] != null)
          message = body['detail'].toString();
      } catch (_) {}
      throw Exception(message);
    }
  }

  /// Reject a booking (owner action). Returns the server message on success.
  Future<String> rejectBooking(
    String bookingId, {
    required String token,
  }) async {
    final url = Uri.parse(
      '${ServerConstants.serverURL}/bookings/$bookingId/reject',
    );
    final res = await client.put(
      url,
      headers: {'x-auth-token': token, 'Content-Type': 'application/json'},
    );

    if (res.statusCode == 200 || res.statusCode == 204) {
      try {
        final Map body = res.body.isNotEmpty ? jsonDecode(res.body) as Map : {};
        if (body.containsKey('message')) return body['message'].toString();
      } catch (_) {}
      return 'Booking rejected';
    } else {
      String message = 'Failed to reject booking (${res.statusCode})';
      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['detail'] != null)
          message = body['detail'].toString();
      } catch (_) {}
      throw Exception(message);
    }
  }
}
