class BookingModel {
  final String id;
  final String userId;
  final String pgRoomId;
  final DateTime? startDate;
  final DateTime? endDate;
  final String status; // PENDING, CONFIRMED, CANCELLED, COMPLETED
  final DateTime? createdAt;

  BookingModel({
    required this.id,
    required this.userId,
    required this.pgRoomId,
    this.startDate,
    this.endDate,
    required this.status,
    this.createdAt,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic d) {
      if (d == null) return null;
      try {
        return DateTime.parse(d.toString());
      } catch (_) {
        return null;
      }
    }

    return BookingModel(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      pgRoomId:
          (json['pg_room_id'] ?? json['pgRoomId'] ?? json['pg_room'] ?? '')
              .toString(),
      startDate: parseDate(json['start_date'] ?? json['startDate']),
      endDate: parseDate(json['end_date'] ?? json['endDate']),
      status: (json['status'] ?? '').toString(),
      createdAt: parseDate(
        json['create_at'] ?? json['created_at'] ?? json['createdAt'],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'pg_room_id': pgRoomId,
      'start_date': startDate?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'status': status,
      'create_at': createdAt?.toIso8601String(),
    };
  }
}
