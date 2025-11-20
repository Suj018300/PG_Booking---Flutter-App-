import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/current_user_notifier.dart';
import '../../models/booking_model.dart';
import '../../repositories/booking_remote_data.dart';
import '../../repositories/booking_repository.dart';

class MyBookingsPage extends ConsumerStatefulWidget {
  const MyBookingsPage({super.key});

  @override
  ConsumerState<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends ConsumerState<MyBookingsPage> {
  final BookingRepositoryImpl _repository = BookingRepositoryImpl(
    remote: BookingRemoteDataSource(),
  );

  bool _isLoading = true;
  String? _error;
  List<BookingModel> _bookings = [];

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    final user = ref.read(currentUserNotifierProvider);
    final token = user?.token;

    if (token == null || token.isEmpty) {
      setState(() {
        _isLoading = false;
        _error = 'Not logged in. Please login to view bookings.';
        _bookings = [];
      });
      // Optionally show a SnackBar with action to navigate to login
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login required to fetch bookings')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      debugPrint(
        'Calling getUserBookings with token: ${token.substring(0, 8)}...',
      );
      final data = await _repository.getUserBookings(authToken: token);
      debugPrint('Got ${data.length} bookings from server');
      if (!mounted) return;
      setState(() => _bookings = data);
    } catch (e, st) {
      debugPrint('Error fetching bookings: $e\n$st');
      if (!mounted) return;
      setState(() => _error = e.toString());
      // optional: show SnackBar for immediate feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load bookings: ${e.toString()}')),
      );
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: RefreshIndicator(
        onRefresh: _fetchBookings,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _ErrorView(message: _error!, onRetry: _fetchBookings)
            : _bookings.isEmpty
            ? const _EmptyState()
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _bookings.length,
                itemBuilder: (_, i) => _BookingCard(booking: _bookings[i]),
              ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingModel booking;
  const _BookingCard({required this.booking});

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
        return Colors.green;
      case 'PENDING':
        return Colors.orange;
      case 'CANCELLED':
        return Colors.red;
      case 'COMPLETED':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Booking ID: ${booking.id.substring(0, 8)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Chip(
                  label: Text(booking.status),
                  backgroundColor: _statusColor(
                    booking.status,
                  ).withOpacity(0.15),
                  labelStyle: TextStyle(
                    color: _statusColor(booking.status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Room ID: ${booking.pgRoomId}'),
            if (booking.startDate != null)
              Text('Start: ${booking.startDate!.toLocal()}'),
            if (booking.endDate != null)
              Text('End: ${booking.endDate!.toLocal()}'),
            const SizedBox(height: 8),
            Text(
              'Status: ${booking.status}',
              style: TextStyle(
                color: _statusColor(booking.status),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'No bookings yet.\nBook a room to see it here!',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
