import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import '../../../../core/providers/current_user_notifier.dart';
import '../../../../core/providers/rooms_notifier.dart';
import '../../models/rooms_model.dart';
import '../../repositories/booking_remote_data.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/home_remote_repository.dart';
import '../../repositories/home_repository.dart';

class RoomDetailPage extends ConsumerStatefulWidget {
  final String roomId;
  final String? authToken;

  const RoomDetailPage({super.key, required this.roomId, this.authToken});

  @override
  ConsumerState<RoomDetailPage> createState() => _RoomDetailPageState();
}

class _RoomDetailPageState extends ConsumerState<RoomDetailPage> {
  final HomeRepositoryImpl _roomRepo = HomeRepositoryImpl(
    remote: HomeRemoteDataSource(),
  );
  late final BookingRepositoryImpl _bookingRepo = BookingRepositoryImpl(
    remote: BookingRemoteDataSource(),
  );

  bool _loading = true;
  String? _error;
  RoomModel? _room;
  bool _bookingInProgress = false;
  bool _isBookedOrRemoved = false;

  // Carousel
  final PageController _pageController = PageController();
  Timer? _autoScrollTimer;
  int _currentPage = 0;
  final Duration _autoScrollInterval = const Duration(seconds: 4);

  @override
  void initState() {
    super.initState();

    _initRoom();

    // Schedule provider listen after first frame to avoid debugDoingBuild assert
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // now safe to call ref.listen
      ref.listen<List<RoomModel>>(roomsProvider, (previous, next) {
        final matched = next.where((r) => r.id == widget.roomId);
        if (matched.isEmpty) {
          if (!_isBookedOrRemoved) {
            setState(() => _isBookedOrRemoved = true);
          }
        } else {
          final updated = matched.first;
          setState(() {
            _room = updated;
            _isBookedOrRemoved = updated.isBooked;
          });
        }
      });
    });

    _startAutoScroll();
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(_autoScrollInterval, (t) {
      final images = _imagesForRoom();
      if (images.isEmpty || !_pageController.hasClients) return;
      _currentPage = (_currentPage + 1) % images.length;
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
  }

  @override
  void dispose() {
    _stopAutoScroll();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _initRoom() async {
    RoomModel? roomFromProvider;
    try {
      roomFromProvider = ref
          .read(roomsProvider)
          .firstWhere((r) => r.id == widget.roomId);
    } catch (_) {
      roomFromProvider = null;
    }

    if (roomFromProvider != null) {
      setState(() {
        _room = roomFromProvider;
        _isBookedOrRemoved = roomFromProvider!.isBooked;
        _loading = false;
      });
      return;
    }

    await _fetchRoomDetail();
  }

  Future<void> _fetchRoomDetail() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final r = await _roomRepo.getRoomById(widget.roomId);
      ref.read(roomsProvider.notifier).updateRoom(r);
      if (!mounted) return;
      setState(() {
        _room = r;
        _isBookedOrRemoved = r.isBooked;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<String> _imagesForRoom() {
    if (_room == null) return [];
    final imgs = <String>[];
    if (_room!.photo1.isNotEmpty) imgs.add(_room!.photo1);
    if (_room!.photo2 != null && _room!.photo2!.isNotEmpty)
      imgs.add(_room!.photo2!);
    if (_room!.photo3 != null && _room!.photo3!.isNotEmpty)
      imgs.add(_room!.photo3!);
    return imgs;
  }

  Future<void> _onBookNow() async {
    final token =
        widget.authToken ?? ref.read(currentUserNotifierProvider)!.token;
    if (token.isEmpty) {
      final goLogin = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Login required'),
          content: const Text('You must be logged in to book. Go to login?'),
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
      if (goLogin == true) Navigator.pushNamed(context, '/login');
      return;
    }

    if (_room == null || _isBookedOrRemoved) return;

    setState(() => _bookingInProgress = true);
    try {
      final booking = await _bookingRepo.createBooking(
        _room!.id,
        authToken: token,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking created — status: ${booking.status}')),
      );
      // Leave provider update to owner approval flow.
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking failed: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _bookingInProgress = false);
    }
  }

  // Open video url if available
  Future<void> _openVideo() async {
    final video = _room?.video;
    if (video == null || video.isEmpty) return;
    final uri = Uri.tryParse(video);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Cannot open video')));
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    try {
      return DateFormat.yMMMd().add_jm().format(dt.toLocal());
    } catch (_) {
      return dt.toIso8601String();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Room Details'),
        actions: [
          if (_room != null)
            IconButton(
              tooltip: 'Share',
              onPressed: () {
                // optional: share link (implement later)
              },
              icon: const Icon(Icons.share),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _ErrorView(message: _error!, onRetry: _fetchRoomDetail)
          : _room == null
          ? const Center(child: Text('Room not found'))
          : RefreshIndicator(
              onRefresh: _fetchRoomDetail,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Carousel
                  _buildCarousel(context),

                  const SizedBox(height: 16),
                  Text(
                    _room!.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(_room!.city, style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 12),
                      if (_room!.capacity != null)
                        Row(
                          children: [
                            const Icon(
                              Icons.people,
                              size: 16,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text('${_room!.capacity}'),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '₹${_room!.price.toStringAsFixed(0)}/month',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_room!.address.isNotEmpty) ...[
                    const Text(
                      'Address',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(_room!.address),
                    const SizedBox(height: 12),
                  ],
                  if (_room!.totalArea != null &&
                      _room!.totalArea!.isNotEmpty) ...[
                    const Text(
                      'Total area',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(_room!.totalArea ?? ''),
                    const SizedBox(height: 12),
                  ],
                  const Text(
                    'Description',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(_room!.description ?? 'No description provided.'),
                  const SizedBox(height: 12),
                  if (_room!.video != null && _room!.video!.isNotEmpty) ...[
                    ElevatedButton.icon(
                      onPressed: _openVideo,
                      icon: const Icon(Icons.play_circle_fill),
                      label: const Text('Play Video'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (isNotNullOrEmpty(_room!.createdAt))
                    Text(
                      'Listed on: ${_formatDate(_room!.createdAt)}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  const SizedBox(height: 20),

                  // Book button & booked badge
                  if (isNotNullOrEmpty(_room!.isBooked) && _room!.isBooked)
                    Chip(
                      label: const Text(
                        'Booked',
                        style: TextStyle(color: Colors.white),
                      ),
                      backgroundColor: Colors.red,
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: (_bookingInProgress || _isBookedOrRemoved)
                            ? null
                            : _onBookNow,
                        icon: _bookingInProgress
                            ? const SizedBox.shrink()
                            : const Icon(Icons.book_online),
                        label: _bookingInProgress
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Book Now'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                        ),
                      ),
                    ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildCarousel(BuildContext context) {
    final images = _imagesForRoom();
    if (images.isEmpty) {
      return Container(
        height: 220,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey[200],
        ),
        child: const Center(child: Icon(Icons.image_not_supported, size: 48)),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: GestureDetector(
            onPanDown: (_) => _stopAutoScroll(),
            onPanCancel: () => _startAutoScroll(),
            child: PageView.builder(
              controller: _pageController,
              itemCount: images.length,
              onPageChanged: (idx) {
                setState(() {
                  _currentPage = idx;
                });
              },
              itemBuilder: (context, index) {
                final url = images[index];
                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    url,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: 220,
                        color: Colors.grey[200],
                        child: const Center(child: CircularProgressIndicator()),
                      );
                    },
                    errorBuilder: (_, __, ___) => Container(
                      height: 220,
                      color: Colors.grey[200],
                      child: const Icon(Icons.broken_image),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        _buildIndicator(images.length),
      ],
    );
  }

  Widget _buildIndicator(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        count,
        (i) => AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: _currentPage == i ? 20 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: _currentPage == i
                ? Theme.of(context).primaryColor
                : Colors.grey[400],
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  bool isNotNullOrEmpty(dynamic v) {
    if (v == null) return false;
    if (v is String) return v.trim().isNotEmpty;
    if (v is bool) return true;
    return true;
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
