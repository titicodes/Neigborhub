class EventModel {
  final String id;
  final String organizerId;
  final String organizerName;
  final String title;
  final String description;
  final String location;
  final DateTime eventDate;
  final DateTime createdAt;
  final List<String> attendees;
  final String? imageUrl;
  final String category;

  EventModel({
    required this.id,
    required this.organizerId,
    required this.organizerName,
    required this.title,
    required this.description,
    required this.location,
    required this.eventDate,
    required this.createdAt,
    this.attendees = const [],
    this.imageUrl,
    this.category = 'General',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'organizerId': organizerId,
      'organizerName': organizerName,
      'title': title,
      'description': description,
      'location': location,
      'eventDate': eventDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'attendees': attendees,
      'imageUrl': imageUrl,
      'category': category,
    };
  }

  factory EventModel.fromMap(Map<String, dynamic> map) {
    return EventModel(
      id: map['id'] ?? '',
      organizerId: map['organizerId'] ?? '',
      organizerName: map['organizerName'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      location: map['location'] ?? '',
      eventDate: map['eventDate'] is String
          ? DateTime.parse(map['eventDate'])
          : DateTime.now(),
      createdAt: map['createdAt'] is String
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
      attendees: List<String>.from(map['attendees'] ?? []),
      imageUrl: map['imageUrl'],
      category: map['category'] ?? 'General',
    );
  }

  bool isAttending(String userId) => attendees.contains(userId);

  bool get isPast => eventDate.isBefore(DateTime.now());
  bool get isToday {
    final now = DateTime.now();
    return eventDate.year == now.year &&
        eventDate.month == now.month &&
        eventDate.day == now.day;
  }
}