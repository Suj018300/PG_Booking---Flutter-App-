import 'dart:convert';

class RoomModel {
  final String id;
  final String title;
  final String address;
  final String city;
  final String description;
  final double price;
  final bool isBooked;
  final String photo1;
  final String? photo2;
  final String? photo3;
  final String? video;
  final String? totalArea;
  final int? capacity;
  final DateTime? createdAt;
  final String? userId; // Owner ID (for owner-side actions)

  RoomModel({
    required this.id,
    required this.title,
    required this.address,
    required this.city,
    required this.description,
    required this.price,
    required this.isBooked,
    required this.photo1,
    this.photo2,
    this.photo3,
    this.video,
    this.totalArea,
    this.capacity,
    this.createdAt,
    this.userId,
  });

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    return RoomModel(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] is String)
          ? double.tryParse(json['price']) ?? 0.0
          : json['price']?.toDouble() ?? 0.0,
      isBooked: json['is_booked'] ?? false,
      photo1: json['photo_1'] ?? '',
      photo2: json['photo_2'],
      photo3: json['photo_3'],
      video: json['video'],
      totalArea: json['total_area'],
      capacity: (json['capacity'] is String)
          ? int.tryParse(json['capacity'])
          : json['capacity'],
      createdAt: json['create_at'] != null
          ? DateTime.tryParse(json['create_at'])
          : null,
      userId: json['user_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'address': address,
      'city': city,
      'description': description,
      'price': price,
      'is_booked': isBooked,
      'photo_1': photo1,
      'photo_2': photo2,
      'photo_3': photo3,
      'video': video,
      'total_area': totalArea,
      'capacity': capacity,
      'create_at': createdAt?.toIso8601String(),
      'user_id': userId,
    };
  }

  static List<RoomModel> listFromJson(String source) {
    final List data = jsonDecode(source);
    return data.map((e) => RoomModel.fromJson(e)).toList();
  }

  RoomModel copyWith({
    String? id,
    String? title,
    String? address,
    String? city,
    String? description,
    double? price,
    bool? isBooked,
    String? photo1,
    String? photo2,
    String? photo3,
    String? video,
    String? totalArea,
    int? capacity,
    DateTime? createdAt,
    String? userId,
  }) {
    return RoomModel(
      id: id ?? this.id,
      title: title ?? this.title,
      address: address ?? this.address,
      city: city ?? this.city,
      description: description ?? this.description,
      price: price ?? this.price,
      isBooked: isBooked ?? this.isBooked,
      photo1: photo1 ?? this.photo1,
      photo2: photo2 ?? this.photo2,
      photo3: photo3 ?? this.photo3,
      video: video ?? this.video,
      totalArea: totalArea ?? this.totalArea,
      capacity: capacity ?? this.capacity,
      createdAt: createdAt ?? this.createdAt,
      userId: userId ?? this.userId,
    );
  }
}
