import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/current_user_notifier.dart';
import '../../../../core/providers/rooms_notifier.dart';
import '../../models/booking_model.dart';
import '../../repositories/booking_remote_data.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/home_remote_repository.dart';
import '../../repositories/home_repository.dart';

class OwnerBookingsPage extends ConsumerStatefulWidget {
  const OwnerBookingsPage({super.key});

  @override
  ConsumerState<OwnerBookingsPage> createState() => _OwnerBookingsPageState();
}

class _OwnerBookingsPageState extends ConsumerState<OwnerBookingsPage> {
  final BookingRepositoryImpl _repository = BookingRepositoryImpl(
    remote: BookingRemoteDataSource(),
  );
  final HomeRepositoryImpl _homeRepo = HomeRepositoryImpl(
    remote: HomeRemoteDataSource(),
  );

  bool _isLoading = true;
  String? _error;
  List<BookingModel> _bookings = [];
  String? _actionInProgressId;

  @override
  void initState() {
    super.initState();
    _fetchOwnerBookings();
  }

  Future<void> _fetchOwnerBookings() async {
    final token = ref.read(currentUserNotifierProvider)!.token;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _repository.getOwnerBookings(token: token);
      setState(() => _bookings = data);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmAndApprove(String bookingId, String roomId) async {
    final token = ref.read(currentUserNotifierProvider)!.token;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approve booking?'),
        content: const Text(
          'Are you sure you want to approve this booking? This will mark the room as booked.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _actionInProgressId = bookingId);
    try {
      final message = await _repository.approveBooking(bookingId, token: token);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));

      // Fetch updated room state from server and update roomsProvider:
      try {
        final updatedRoom = await _homeRepo.getRoomById(roomId);
        // If room became booked, remove from available rooms state so Home updates.
        if (updatedRoom.isBooked) {
          ref.read(roomsProvider.notifier).removeRoomById(updatedRoom.id);
        } else {
          ref.read(roomsProvider.notifier).updateRoom(updatedRoom);
        }
      } catch (e) {
        // If fetch fails just reload rooms (best-effort)
        try {
          await ref.read(roomsProvider.notifier).loadAll();
        } catch (_) {}
      }

      await _fetchOwnerBookings();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Approve failed: ${e.toString()}')),
      );
    } finally {
      setState(() => _actionInProgressId = null);
    }
  }

  Future<void> _confirmAndReject(String bookingId) async {
    final token = ref.read(currentUserNotifierProvider)!.token;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject booking?'),
        content: const Text('Are you sure you want to reject this booking?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _actionInProgressId = bookingId);
    try {
      final message = await _repository.rejectBooking(bookingId, token: token);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      await _fetchOwnerBookings();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Reject failed: ${e.toString()}')));
    } finally {
      setState(() => _actionInProgressId = null);
    }
  }

  Future<bool?> _showLoginPrompt() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Login required'),
        content: const Text(
          'You must be logged in as owner to manage bookings. Go to login?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Login'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Owner Bookings'),
        actions: [
          IconButton(
            onPressed: () async {
              Navigator.pushReplacementNamed(context, '/signup');
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/upload_pg'),
        label: const Text('List a PG'),
        icon: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: _fetchOwnerBookings,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _ErrorView(message: _error!, onRetry: _fetchOwnerBookings)
            : _bookings.isEmpty
            ? const _EmptyState()
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 12),
                physics: const AlwaysScrollableScrollPhysics(),
                itemBuilder: (_, i) => _OwnerBookingCard(
                  booking: _bookings[i],
                  onApprove: () => _confirmAndApprove(
                    _bookings[i].id,
                    _bookings[i].pgRoomId,
                  ),
                  onReject: () => _confirmAndReject(_bookings[i].id),
                  actionInProgressId: _actionInProgressId,
                ),
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemCount: _bookings.length,
              ),
      ),
    );
  }
}

class _OwnerBookingCard extends StatelessWidget {
  final BookingModel booking;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final String? actionInProgressId;

  const _OwnerBookingCard({
    required this.booking,
    required this.onApprove,
    required this.onReject,
    this.actionInProgressId,
  });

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
    final pending = booking.status.toUpperCase() == 'PENDING';
    final actionLoading = actionInProgressId == booking.id;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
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
                Expanded(
                  child: Text(
                    booking.id.length > 10
                        ? 'Booking ${booking.id.substring(0, 8)}'
                        : 'Booking ${booking.id}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Chip(
                  label: Text(booking.status),
                  backgroundColor: _statusColor(
                    booking.status,
                  ).withOpacity(0.12),
                  labelStyle: TextStyle(
                    color: _statusColor(booking.status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Room: ${booking.pgRoomId}'),
            if (booking.createdAt != null) ...[
              const SizedBox(height: 6),
              Text('Created: ${booking.createdAt!.toLocal()}'),
            ],
            const SizedBox(height: 12),
            // Action buttons for owner
            Row(
              children: [
                if (pending)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: actionLoading ? null : onApprove,
                      icon: actionLoading
                          ? const SizedBox.shrink()
                          : const Icon(Icons.check),
                      label: actionLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Approve'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: OutlinedButton(
                      onPressed: null,
                      child: const Text('Approve'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                    ),
                  ),
                const SizedBox(width: 12),
                if (pending)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: actionLoading ? null : onReject,
                      icon: actionLoading
                          ? const SizedBox.shrink()
                          : const Icon(Icons.close),
                      label: actionLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Reject'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: OutlinedButton(
                      onPressed: null,
                      child: const Text('Reject'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                    ),
                  ),
              ],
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
        'No bookings for your PGs yet.',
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
