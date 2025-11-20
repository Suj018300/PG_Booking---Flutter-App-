import 'dart:io';

import '../models/booking_model.dart';
import '../models/rooms_model.dart';
import 'booking_remote_data.dart';

abstract class BookingRepository {
  Future<BookingModel> createBooking(String roomId, {String? authToken});
  Future<List<BookingModel>> getUserBookings({required String authToken});
  Future<List<BookingModel>> getOwnerBookings({required String token});
  Future<String> approveBooking(String bookingId, {required String token});
  Future<String> rejectBooking(String bookingId, {required String token});
}

class BookingRepositoryImpl implements BookingRepository {
  final BookingRemoteDataSource remote;
  BookingRepositoryImpl({required this.remote});

  @override
  Future<BookingModel> createBooking(String roomId, {String? authToken}) {
    return remote.createBooking(roomId, authToken: authToken);
  }

  @override
  Future<List<BookingModel>> getUserBookings({required String authToken}) {
    return remote.fetchUserBookings(authToken: authToken);
  }

  @override
  Future<List<BookingModel>> getOwnerBookings({required String token}) {
    return remote.fetchOwnerBookings(token: token);
  }

  @override
  Future<String> approveBooking(String bookingId, {required String token}) {
    return remote.approveBooking(bookingId, token: token);
  }

  @override
  Future<String> rejectBooking(String bookingId, {required String token}) {
    return remote.rejectBooking(bookingId, token: token);
  }
}
