import 'package:client/core/providers/current_user_notifier.dart';
import 'package:client/features/home/view/pages/room_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/rooms_notifier.dart';
import '../../models/rooms_model.dart';
import '../../repositories/home_remote_repository.dart';
import '../../repositories/home_repository.dart';

class PgHomePage extends ConsumerStatefulWidget {
  const PgHomePage({super.key});

  @override
  ConsumerState<PgHomePage> createState() => _PgHomePageState();
}

class _PgHomePageState extends ConsumerState<PgHomePage> {
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeLoadRooms());
  }

  Future<void> _maybeLoadRooms() async {
    final rooms = ref.read(roomsProvider);
    if (rooms.isEmpty) await _loadRooms();
  }

  Future<void> _loadRooms() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await ref.read(roomsProvider.notifier).loadAll();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rooms = ref.watch(roomsProvider);

    final recentRooms = List<RoomModel>.from(rooms)
      ..removeWhere((r) => r.createdAt == null)
      ..sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
    final recentTop = recentRooms.take(10).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('PG Booking'), centerTitle: true),
      body: RefreshIndicator(
        onRefresh: _loadRooms,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _ErrorView(message: _error!, onRetry: _loadRooms)
            : (rooms.isEmpty)
            ? const Center(child: Text('No rooms available'))
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recently Added',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // ✅ Fix: give bounded height to ListView
                      if (recentTop.isEmpty)
                        const Text('No recent rooms found')
                      else
                        SizedBox(
                          height: 280,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: recentTop.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 0),
                            itemBuilder: (context, index) {
                              final room = recentTop[index];
                              return SizedBox(
                                width: 280,
                                child: _RecentRoomCard(room: room),
                              );
                            },
                          ),
                        ),

                      const SizedBox(height: 18),
                      const Text(
                        'All Rooms',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // ✅ Fix: shrinkWrap true, never scrollable
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: rooms.length,
                        itemBuilder: (_, i) {
                          final room = rooms[i];
                          return GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RoomDetailPage(roomId: room.id),
                              ),
                            ),
                            child: _RoomTile(room: room),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _RecentRoomCard extends StatelessWidget {
  final RoomModel room;
  const _RecentRoomCard({required this.room});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RoomDetailPage(roomId: room.id),
          ),
        );
      },
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          height: 280, // ⬆️ increased from 230 to 250
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 160,
                width: double.infinity,
                child: Image.network(
                  room.photo1.isNotEmpty
                      ? room.photo1
                      : 'https://via.placeholder.com/300x160?text=No+Image',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey[300],
                    child: const Icon(Icons.image_not_supported, size: 40),
                  ),
                ),
              ),
              Expanded(
                // ✅ makes details take available space
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Text(
                        room.title.isNotEmpty ? room.title : 'Untitled Room',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              room.city,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      // const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            Icons.currency_rupee,
                            size: 14,
                            color: Colors.green.shade700,
                          ),
                          Text(
                            '${room.price.toStringAsFixed(0)}/month',
                            style: TextStyle(
                              color: Colors.green.shade700,
                              fontWeight: FontWeight.bold,
                              fontSize: 24,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomTile extends StatelessWidget {
  final RoomModel room;
  const _RoomTile({required this.room});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            room.photo1,
            width: 60,
            height: 60,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 60,
              height: 60,
              color: Colors.grey[300],
              child: const Icon(Icons.image_not_supported),
            ),
          ),
        ),
        title: Text(
          room.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(room.city),
        trailing: Text(
          '₹${room.price.toStringAsFixed(0)}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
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
