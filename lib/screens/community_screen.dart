import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../models/running_event.dart';
import '../models/user_profile.dart';
import '../services/community_service.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import 'event_detail_screen.dart';
import 'create_event_screen.dart';
import 'running_places_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen>
    with SingleTickerProviderStateMixin {
  final CommunityService communityService = CommunityService();
  final StorageService storage = StorageService();
  final Uuid uuid = const Uuid();
  final NotificationService notifications = NotificationService();
  StreamSubscription<List<RunningEvent>>? eventSubscription;

  late TabController tabController;

  UserProfile profile = UserProfile.initial();
  List<RunningEvent> allEvents = [];
  List<RunningEvent> searchedEvents = [];

  bool isLoading = true;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();

    tabController = TabController(length: 3, vsync: this);

    startRealtimeUpdates();
  }

  Future<void> startRealtimeUpdates() async {
    profile = await storage.loadProfile();
    await eventSubscription?.cancel();
    eventSubscription = communityService.watchEvents().listen(
      (events) {
        if (!mounted) return;
        setState(() {
          allEvents = events;
          searchedEvents = applySearch(events, searchQuery);
          isLoading = false;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() => isLoading = false);
        showMessage('Unable to receive live Community updates.');
      },
    );
  }

  @override
  void dispose() {
    eventSubscription?.cancel();
    tabController.dispose();
    super.dispose();
  }

  Future<void> openCreateEventScreen() async {
    final bool? created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreateEventScreen()),
    );

    if (created == true && mounted) {
      await loadCommunityData();
      tabController.animateTo(1);
    }
  }

  Future<void> loadCommunityData() async {
    try {
      final UserProfile loadedProfile = await storage.loadProfile();

      final List<RunningEvent> loadedEvents = await communityService
          .loadEvents();

      if (!mounted) return;

      setState(() {
        profile = loadedProfile;
        allEvents = loadedEvents;
        searchedEvents = applySearch(loadedEvents, searchQuery);
        isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Unable to load community data: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showMessage('Unable to load community events.');
    }
  }

  List<RunningEvent> applySearch(List<RunningEvent> events, String query) {
    return communityService.searchEvents(events: events, query: query);
  }

  void updateSearch(String value) {
    setState(() {
      searchQuery = value;
      searchedEvents = applySearch(allEvents, value);
    });
  }

  Future<void> openEventDetail(RunningEvent event) async {
    final bool? changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EventDetailScreen(event: event, currentUserName: profile.name),
      ),
    );

    if (changed == true && mounted) {
      await loadCommunityData();
    } else if (mounted) {
      await loadCommunityData();
    }
  }

  Future<void> joinEvent(RunningEvent event) async {
    try {
      final List<RunningEvent> updatedEvents = await communityService.joinEvent(
        eventId: event.id,
        userName: profile.name,
      );

      if (!mounted) return;

      setState(() {
        allEvents = updatedEvents;
        searchedEvents = applySearch(updatedEvents, searchQuery);
      });

      showMessage('You joined ${event.title}.');
      if (profile.notificationsEnabled) {
        await notifications.scheduleEventReminder(event);
      }
    } catch (error) {
      showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> leaveEvent(RunningEvent event) async {
    try {
      final List<RunningEvent> updatedEvents = await communityService
          .leaveEvent(eventId: event.id, userName: profile.name);

      if (!mounted) return;

      setState(() {
        allEvents = updatedEvents;
        searchedEvents = applySearch(updatedEvents, searchQuery);
      });

      showMessage('You left ${event.title}.');
      await notifications.cancelEventReminder(event.id);
    } catch (error) {
      showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> deleteEvent(RunningEvent event) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Event'),
          content: Text('Delete "${event.title}" permanently?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      final List<RunningEvent> updatedEvents = await communityService
          .deleteEvent(eventId: event.id, userName: profile.name);

      if (!mounted) return;

      setState(() {
        allEvents = updatedEvents;
        searchedEvents = applySearch(updatedEvents, searchQuery);
      });

      showMessage('Event deleted.');
      await notifications.cancelEventReminder(event.id);
    } catch (error) {
      showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  void showMessage(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  List<RunningEvent> get upcomingEvents {
    return communityService.getUpcomingEvents(searchedEvents);
  }

  List<RunningEvent> get createdEvents {
    return communityService.getCreatedEvents(
      events: searchedEvents,
      userName: profile.name,
    );
  }

  List<RunningEvent> get joinedEvents {
    return communityService.getJoinedEvents(
      events: searchedEvents,
      userName: profile.name,
    );
  }

  Widget buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: TextField(
        onChanged: updateSearch,
        decoration: InputDecoration(
          hintText: 'Search event or location...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: searchQuery.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    updateSearch('');
                    FocusScope.of(context).unfocus();
                  },
                  icon: const Icon(Icons.close),
                ),
          filled: true,
          fillColor: const Color(0xFF11182B),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget buildEventList(
    List<RunningEvent> events, {
    required String emptyMessage,
  }) {
    if (events.isEmpty) {
      return RefreshIndicator(
        onRefresh: loadCommunityData,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            const Icon(Icons.event_busy, size: 68, color: Colors.white38),
            const SizedBox(height: 16),
            Center(
              child: Text(
                emptyMessage,
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadCommunityData,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
        itemCount: events.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: buildEventCard(events[index]),
          );
        },
      ),
    );
  }

  Widget buildEventCard(RunningEvent event) {
    final bool joined = event.hasJoined(profile.name);
    final bool organizer = event.isOrganizer(profile.name);

    final String dateText = DateFormat(
      'EEE, dd MMM yyyy',
    ).format(event.dateTime);

    final String timeText = DateFormat('hh:mm a').format(event.dateTime);

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () {
        openEventDetail(event);
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF11182B),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: organizer
                ? Colors.purpleAccent.withValues(alpha: 0.45)
                : joined
                ? Colors.greenAccent.withValues(alpha: 0.40)
                : Colors.cyanAccent.withValues(alpha: 0.20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.cyanAccent.withValues(alpha: 0.07),
              blurRadius: 18,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
                    ),
                  ),
                  child: const Icon(
                    Icons.directions_run,
                    color: Colors.black,
                    size: 29,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 17,
                            color: Colors.cyanAccent,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              event.location,
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (organizer)
                  const Chip(label: Text('Organizer'))
                else if (joined)
                  const Chip(label: Text('Joined')),
              ],
            ),
            const SizedBox(height: 17),
            Row(
              children: [
                buildEventInfo(Icons.calendar_month, dateText),
                const SizedBox(width: 14),
                buildEventInfo(Icons.access_time, timeText),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                buildEventInfo(
                  Icons.social_distance,
                  '${event.distanceKm.toStringAsFixed(1)} km',
                ),
                const SizedBox(width: 14),
                buildEventInfo(
                  Icons.groups_outlined,
                  '${event.participantCount}/${event.maximumParticipants}',
                ),
              ],
            ),
            const SizedBox(height: 15),
            Text(
              event.description,
              style: const TextStyle(color: Colors.white70, height: 1.4),
            ),
            const SizedBox(height: 15),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: event.participationProgress,
                minHeight: 9,
                backgroundColor: Colors.white12,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              event.isFull
                  ? 'Event is full'
                  : '${event.maximumParticipants - event.participantCount} place(s) remaining',
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: organizer
                      ? OutlinedButton.icon(
                          onPressed: () {
                            deleteEvent(event);
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Delete'),
                        )
                      : joined
                      ? OutlinedButton.icon(
                          onPressed: () {
                            leaveEvent(event);
                          },
                          icon: const Icon(Icons.logout),
                          label: const Text('Leave'),
                        )
                      : ElevatedButton.icon(
                          onPressed: event.isFull || event.isPast
                              ? null
                              : () {
                                  joinEvent(event);
                                },
                          icon: const Icon(Icons.group_add_outlined),
                          label: const Text('Join Run'),
                        ),
                ),
                const SizedBox(width: 10),
                IconButton.outlined(
                  tooltip: 'View participants',
                  onPressed: () {
                    showParticipants(event);
                  },
                  icon: const Icon(Icons.people_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildEventInfo(IconData icon, String text) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.cyanAccent),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> showParticipants(RunningEvent event) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11182B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${event.title} Participants',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                if (event.participantNames.isEmpty)
                  const Text('No participants yet.')
                else
                  ...event.participantNames.map((name) {
                    final bool isOrganizer =
                        name.trim().toLowerCase() ==
                        event.organizerName.trim().toLowerCase();

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: Colors.cyanAccent.withValues(
                          alpha: 0.15,
                        ),
                        child: Text(name.isEmpty ? '?' : name[0].toUpperCase()),
                      ),
                      title: Text(name),
                      trailing: isOrganizer
                          ? const Chip(label: Text('Organizer'))
                          : null,
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Research Running Places',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RunningPlacesScreen()),
              );
            },
            icon: const Icon(Icons.map_outlined),
          ),
        ],
        title: const Text('Runner Community'),
        centerTitle: true,
        bottom: TabBar(
          controller: tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.explore_outlined), text: 'Upcoming'),
            Tab(icon: Icon(Icons.event_note), text: 'My Events'),
            Tab(icon: Icon(Icons.groups_outlined), text: 'Joined'),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                buildSearchBar(),
                Expanded(
                  child: TabBarView(
                    controller: tabController,
                    children: [
                      buildEventList(
                        upcomingEvents,
                        emptyMessage: 'No upcoming running events found.',
                      ),
                      buildEventList(
                        createdEvents,
                        emptyMessage: 'You have not created any events.',
                      ),
                      buildEventList(
                        joinedEvents,
                        emptyMessage: 'You have not joined any events.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: openCreateEventScreen,
        icon: const Icon(Icons.add),
        label: const Text('Create Event'),
      ),
    );
  }
}
