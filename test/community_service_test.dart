import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/models/running_event.dart';
import 'package:myapp/services/community_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  RunningEvent event(String id, String organizer) => RunningEvent(
    id: id,
    title: 'Weekend Run',
    description: 'Easy community run',
    location: 'Kampar',
    latitude: 4.33,
    longitude: 101.14,
    dateTime: DateTime(2030, 8, 24, 8),
    distanceKm: 5,
    difficulty: EventDifficulty.beginner,
    organizerName: organizer,
    participantNames: [organizer],
    maximumParticipants: 10,
    tags: const ['Easy'],
    imagePath: '',
    createdAt: DateTime(2030, 8, 20),
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'empty storage stays empty instead of creating demo invitations',
    () async {
      final List<RunningEvent> events = await CommunityService().loadEvents();
      expect(events, isEmpty);
    },
  );

  test('removes legacy demo records but preserves user invitations', () async {
    final RunningEvent demo = event('demo_old_event', 'Demo');
    final RunningEvent userEvent = event('user_event', 'Runner');
    SharedPreferences.setMockInitialValues({
      CommunityService.eventsKey: [demo.toJson(), userEvent.toJson()],
    });

    final CommunityService service = CommunityService();
    final List<RunningEvent> loaded = await service.loadEvents();
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    expect(loaded.map((item) => item.id), ['user_event']);
    expect(prefs.getStringList(CommunityService.eventsKey), hasLength(1));
  });

  test('created invitations remain available after reload', () async {
    final CommunityService service = CommunityService();
    await service.createEvent(event('created_event', 'Runner'));

    final List<RunningEvent> loaded = await service.loadEvents();
    expect(loaded.single.id, 'created_event');
  });
}
