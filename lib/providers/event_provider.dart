import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../model/event_model.dart';

class EventProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final List<EventModel> _events = [];
  bool _isLoading = false;

  List<EventModel> get events => _events;
  List<EventModel> get upcomingEvents =>
      _events.where((e) => !e.isPast).toList();
  bool get isLoading => _isLoading;

  Future<void> loadEvents() async {
    _isLoading = true;
    notifyListeners();

    try {
      final snapshot = await _firestore
          .collection('events')
          .orderBy('eventDate', descending: false)
          .get();

      _events.clear();
      for (var doc in snapshot.docs) {
        _events.add(EventModel.fromMap(doc.data()));
      }
    } catch (e) {
      debugPrint('Error loading events: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Stream<List<EventModel>> getEventsStream() {
    return _firestore
        .collection('events')
        .orderBy('eventDate', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => EventModel.fromMap(doc.data()))
        .toList());
  }

  Future<bool> createEvent({
    required String organizerId,
    required String organizerName,
    required String title,
    required String description,
    required String location,
    required DateTime eventDate,
    String? imageUrl,
    String category = 'General',
  }) async {
    try {
      final event = EventModel(
        id: const Uuid().v4(),
        organizerId: organizerId,
        organizerName: organizerName,
        title: title,
        description: description,
        location: location,
        eventDate: eventDate,
        createdAt: DateTime.now(),
        imageUrl: imageUrl,
        category: category,
      );

      await _firestore.collection('events').doc(event.id).set(event.toMap());
      _events.add(event);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error creating event: $e');
      return false;
    }
  }

  Future<void> toggleAttendance(String eventId, String userId) async {
    try {
      final eventRef = _firestore.collection('events').doc(eventId);
      final doc = await eventRef.get();

      if (doc.exists) {
        final event = EventModel.fromMap(doc.data()!);
        List<String> updatedAttendees = List.from(event.attendees);

        if (updatedAttendees.contains(userId)) {
          updatedAttendees.remove(userId);
        } else {
          updatedAttendees.add(userId);
        }

        await eventRef.update({'attendees': updatedAttendees});

        final index = _events.indexWhere((e) => e.id == eventId);
        if (index != -1) {
          _events[index] = EventModel.fromMap({
            ...doc.data()!,
            'attendees': updatedAttendees,
          });
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error toggling attendance: $e');
    }
  }

  Future<void> deleteEvent(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).delete();
      _events.removeWhere((event) => event.id == eventId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting event: $e');
    }
  }
}