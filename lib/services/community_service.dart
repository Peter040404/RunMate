import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/running_event.dart';

class CommunityService {
  static const String eventsKey = 'runmate_community_events';
  static const String collectionName = 'running_events';

  bool get _usesFirebase => Firebase.apps.isNotEmpty;

  CollectionReference<Map<String, dynamic>> get _eventsCollection =>
      FirebaseFirestore.instance.collection(collectionName);

  Future<User> _currentUser() async {
    final FirebaseAuth auth = FirebaseAuth.instance;
    return auth.currentUser ?? (await auth.signInAnonymously()).user!;
  }

  Stream<List<RunningEvent>> watchEvents() async* {
    if (!_usesFirebase) {
      yield await loadEvents();
      return;
    }
    await _currentUser();
    yield* _eventsCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((document) {
        return RunningEvent.fromMap(document.data()).copyWith(id: document.id);
      }).toList()..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    });
  }

  Future<List<RunningEvent>> loadEvents() async {
    if (_usesFirebase) {
      await _currentUser();
      final QuerySnapshot<Map<String, dynamic>> snapshot =
          await _eventsCollection.get();
      final List<RunningEvent> cloudEvents = snapshot.docs.map((document) {
        return RunningEvent.fromMap(document.data()).copyWith(id: document.id);
      }).toList()..sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return cloudEvents;
    }

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> storedEvents = prefs.getStringList(eventsKey) ?? [];
    final List<RunningEvent> events = [];

    for (final String source in storedEvents) {
      try {
        final RunningEvent event = RunningEvent.fromJson(source);
        if (!event.id.startsWith('demo_')) {
          events.add(event);
        }
      } catch (_) {
        // A damaged local record must not prevent valid invitations loading.
      }
    }

    events.sort((a, b) => a.dateTime.compareTo(b.dateTime));

    if (events.length != storedEvents.length) {
      await saveEvents(events);
    }
    return events;
  }

  Future<void> saveEvents(List<RunningEvent> events) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      eventsKey,
      events.map((event) => event.toJson()).toList(),
    );
  }

  Future<List<RunningEvent>> createEvent(RunningEvent event) async {
    if (_usesFirebase) {
      final User user = await _currentUser();
      final RunningEvent cloudEvent = event.copyWith(
        organizerUid: user.uid,
        participantUids: <String>{...event.participantUids, user.uid}.toList(),
      );
      await _eventsCollection.doc(cloudEvent.id).set(cloudEvent.toMap());
      return loadEvents();
    }

    final List<RunningEvent> events = await loadEvents();
    events.add(event);
    events.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    await saveEvents(events);
    return events;
  }

  Future<List<RunningEvent>> joinEvent({
    required String eventId,
    required String userName,
  }) async {
    if (_usesFirebase) {
      final User user = await _currentUser();
      final DocumentReference<Map<String, dynamic>> reference =
          _eventsCollection.doc(eventId);
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final DocumentSnapshot<Map<String, dynamic>> snapshot =
            await transaction.get(reference);
        if (!snapshot.exists || snapshot.data() == null) {
          throw Exception('Running event not found.');
        }
        final RunningEvent event = RunningEvent.fromMap(snapshot.data()!);
        if (event.isPast) throw Exception('You cannot join a past event.');
        if (event.isCancelled) throw Exception('This event is cancelled.');
        if (event.participantUids.contains(user.uid)) return;
        if (event.isFull) {
          throw Exception('This running event is already full.');
        }
        transaction.update(reference, {
          'participantUids': [...event.participantUids, user.uid],
          'participantNames': [...event.participantNames, userName],
        });
      });
      return loadEvents();
    }

    final List<RunningEvent> events = await loadEvents();
    final int index = events.indexWhere((event) => event.id == eventId);
    if (index == -1) throw Exception('Running event not found.');

    final RunningEvent event = events[index];
    if (event.isPast) throw Exception('You cannot join a past event.');
    if (event.hasJoined(userName)) return events;
    if (event.isFull) {
      throw Exception('This running event is already full.');
    }

    events[index] = event.copyWith(
      participantNames: [...event.participantNames, userName],
    );
    await saveEvents(events);
    return events;
  }

  Future<List<RunningEvent>> leaveEvent({
    required String eventId,
    required String userName,
  }) async {
    if (_usesFirebase) {
      final User user = await _currentUser();
      final DocumentReference<Map<String, dynamic>> reference =
          _eventsCollection.doc(eventId);
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final DocumentSnapshot<Map<String, dynamic>> snapshot =
            await transaction.get(reference);
        if (!snapshot.exists || snapshot.data() == null) {
          throw Exception('Running event not found.');
        }
        final RunningEvent event = RunningEvent.fromMap(snapshot.data()!);
        if (event.organizerUid == user.uid) {
          throw Exception(
            'The organizer cannot leave their own event. Delete the event instead.',
          );
        }
        final List<String> participantUids = <String>[];
        final List<String> participantNames = <String>[];
        for (int index = 0; index < event.participantUids.length; index++) {
          if (event.participantUids[index] == user.uid) continue;
          participantUids.add(event.participantUids[index]);
          if (index < event.participantNames.length) {
            participantNames.add(event.participantNames[index]);
          }
        }
        transaction.update(reference, {
          'participantUids': participantUids,
          'participantNames': participantNames,
        });
      });
      return loadEvents();
    }

    final List<RunningEvent> events = await loadEvents();
    final int index = events.indexWhere((event) => event.id == eventId);
    if (index == -1) throw Exception('Running event not found.');

    final RunningEvent event = events[index];
    if (event.isOrganizer(userName)) {
      throw Exception(
        'The organizer cannot leave their own event. Delete the event instead.',
      );
    }

    events[index] = event.copyWith(
      participantNames: event.participantNames.where((name) {
        return name.trim().toLowerCase() != userName.trim().toLowerCase();
      }).toList(),
    );
    await saveEvents(events);
    return events;
  }

  Future<List<RunningEvent>> deleteEvent({
    required String eventId,
    required String userName,
  }) async {
    if (_usesFirebase) {
      final User user = await _currentUser();
      final DocumentReference<Map<String, dynamic>> reference =
          _eventsCollection.doc(eventId);
      final DocumentSnapshot<Map<String, dynamic>> snapshot = await reference
          .get();
      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Running event not found.');
      }
      final RunningEvent event = RunningEvent.fromMap(snapshot.data()!);
      if (event.organizerUid != user.uid) {
        throw Exception('Only the organizer can delete this event.');
      }
      await reference.delete();
      return loadEvents();
    }

    final List<RunningEvent> events = await loadEvents();
    final int index = events.indexWhere((event) => event.id == eventId);
    if (index == -1) throw Exception('Running event not found.');
    if (!events[index].isOrganizer(userName)) {
      throw Exception('Only the organizer can delete this event.');
    }

    events.removeAt(index);
    await saveEvents(events);
    return events;
  }

  List<RunningEvent> getUpcomingEvents(List<RunningEvent> events) {
    return events
        .where((event) => event.dateTime.isAfter(DateTime.now()))
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  List<RunningEvent> getCreatedEvents({
    required List<RunningEvent> events,
    required String userName,
  }) {
    final String? uid = _usesFirebase
        ? FirebaseAuth.instance.currentUser?.uid
        : null;
    return events.where((event) {
      return uid != null && event.organizerUid.isNotEmpty
          ? event.organizerUid == uid
          : event.isOrganizer(userName);
    }).toList();
  }

  List<RunningEvent> getJoinedEvents({
    required List<RunningEvent> events,
    required String userName,
  }) {
    final String? uid = _usesFirebase
        ? FirebaseAuth.instance.currentUser?.uid
        : null;
    return events.where((event) {
      if (uid != null && event.participantUids.isNotEmpty) {
        return event.participantUids.contains(uid) && event.organizerUid != uid;
      }
      return event.hasJoined(userName) && !event.isOrganizer(userName);
    }).toList();
  }

  List<RunningEvent> searchEvents({
    required List<RunningEvent> events,
    required String query,
  }) {
    final String keyword = query.trim().toLowerCase();
    if (keyword.isEmpty) return events;
    return events.where((event) {
      return event.title.toLowerCase().contains(keyword) ||
          event.location.toLowerCase().contains(keyword) ||
          event.description.toLowerCase().contains(keyword);
    }).toList();
  }
}
