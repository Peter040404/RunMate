import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../models/running_event.dart';
import '../services/community_service.dart';

class EventDetailScreen extends StatefulWidget {
  final RunningEvent event;
  final String currentUserName;

  const EventDetailScreen({
    super.key,
    required this.event,
    required this.currentUserName,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final CommunityService communityService = CommunityService();

  late RunningEvent event;

  bool isProcessing = false;

  @override
  void initState() {
    super.initState();
    event = widget.event;
  }

  bool get isOrganizer {
    return event.isOrganizer(widget.currentUserName);
  }

  bool get hasJoined {
    return event.hasJoined(widget.currentUserName);
  }

  bool get hasValidLocation {
    return event.latitude != 0 && event.longitude != 0;
  }

  Color get difficultyColor {
    switch (event.difficulty) {
      case EventDifficulty.beginner:
        return Colors.greenAccent;

      case EventDifficulty.intermediate:
        return Colors.orangeAccent;

      case EventDifficulty.advanced:
        return Colors.redAccent;
    }
  }

  Color get statusColor {
    switch (event.status) {
      case EventStatus.upcoming:
        return Colors.cyanAccent;

      case EventStatus.full:
        return Colors.orangeAccent;

      case EventStatus.completed:
        return Colors.white54;

      case EventStatus.cancelled:
        return Colors.redAccent;
    }
  }

  String get availabilityText {
    if (event.isCancelled) {
      return 'This event has been cancelled';
    }

    if (event.isPast) {
      return 'This event has already ended';
    }

    if (event.isFull) {
      return 'Event is full';
    }

    if (event.remainingSlots <= 2) {
      return 'Almost full — only '
          '${event.remainingSlots} slot(s) left';
    }

    return '${event.remainingSlots} slot(s) available';
  }

  Future<void> refreshEvent() async {
    final List<RunningEvent> events = await communityService.loadEvents();

    final int index = events.indexWhere((item) => item.id == event.id);

    if (!mounted) return;

    if (index == -1) {
      Navigator.pop(context, true);
      return;
    }

    setState(() {
      event = events[index];
    });
  }

  Future<void> joinEvent() async {
    if (isProcessing) return;

    setState(() {
      isProcessing = true;
    });

    try {
      await communityService.joinEvent(
        eventId: event.id,
        userName: widget.currentUserName,
      );

      await refreshEvent();

      showMessage('You joined ${event.title}.');
    } catch (error) {
      showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  Future<void> leaveEvent() async {
    if (isProcessing) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Leave Event'),
          content: Text('Leave "${event.title}"?'),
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
              child: const Text('Leave'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() {
      isProcessing = true;
    });

    try {
      await communityService.leaveEvent(
        eventId: event.id,
        userName: widget.currentUserName,
      );

      await refreshEvent();

      showMessage('You left ${event.title}.');
    } catch (error) {
      showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  Future<void> deleteEvent() async {
    if (isProcessing) return;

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

    setState(() {
      isProcessing = true;
    });

    try {
      await communityService.deleteEvent(
        eventId: event.id,
        userName: widget.currentUserName,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      showMessage(error.toString().replaceFirst('Exception: ', ''));

      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget buildHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.cyanAccent.withValues(alpha: 0.22),
            blurRadius: 22,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.directions_run,
              color: Colors.black,
              size: 42,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            event.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              buildHeroChip(event.difficultyLabel, difficultyColor),
              buildHeroChip(event.statusLabel, statusColor),
              if (event.isMorningRun)
                buildHeroChip('Morning', Colors.amberAccent),
              if (event.isEveningRun)
                buildHeroChip('Evening', Colors.deepOrangeAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildHeroChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.8)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget buildCountdownCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF11182B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          const Text(
            'Event Countdown',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            event.countdownText,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: statusColor,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            availabilityText,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget buildInformationCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            buildInfoTile(
              icon: Icons.location_on_outlined,
              title: 'Location',
              value: event.location,
            ),
            buildInfoTile(
              icon: Icons.calendar_month,
              title: 'Date',
              value: DateFormat('EEEE, dd MMMM yyyy').format(event.dateTime),
            ),
            buildInfoTile(
              icon: Icons.access_time,
              title: 'Time',
              value: DateFormat('hh:mm a').format(event.dateTime),
            ),
            buildInfoTile(
              icon: Icons.social_distance,
              title: 'Distance',
              value: '${event.distanceKm.toStringAsFixed(1)} km',
            ),
            buildInfoTile(
              icon: Icons.signal_cellular_alt,
              title: 'Difficulty',
              value: event.difficultyLabel,
            ),
            buildInfoTile(
              icon: Icons.person_outline,
              title: 'Organizer',
              value: event.organizerName,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildInfoTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.cyanAccent),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white70, fontSize: 13),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
    );
  }

  Widget buildMapCard() {
    final LatLng point = LatLng(event.latitude, event.longitude);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Location Map',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Container(
          height: 260,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFF11182B),
          ),
          child: !hasValidLocation
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.map_outlined, size: 48, color: Colors.white38),
                      SizedBox(height: 10),
                      Text(
                        'Map location is not available',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                )
              : FlutterMap(
                  options: MapOptions(initialCenter: point, initialZoom: 15),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.runmate.app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: point,
                          width: 54,
                          height: 54,
                          child: const Icon(
                            Icons.location_on,
                            color: Colors.redAccent,
                            size: 46,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget buildParticipationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF11182B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Participants',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              Text(
                '${event.participantCount}/'
                '${event.maximumParticipants}',
                style: const TextStyle(
                  color: Colors.cyanAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: event.participationProgress,
              minHeight: 11,
              backgroundColor: Colors.white12,
            ),
          ),
          const SizedBox(height: 14),
          if (event.participantNames.isEmpty)
            const Text(
              'No participants yet.',
              style: TextStyle(color: Colors.white70),
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 14,
              children: event.participantNames.map((name) {
                final bool organizer =
                    name.trim().toLowerCase() ==
                    event.organizerName.trim().toLowerCase();

                return SizedBox(
                  width: 72,
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: organizer
                            ? Colors.purpleAccent.withValues(alpha: 0.22)
                            : Colors.cyanAccent.withValues(alpha: 0.16),
                        child: Text(
                          name.isEmpty ? '?' : name[0].toUpperCase(),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                      if (organizer)
                        const Text(
                          'Organizer',
                          style: TextStyle(
                            color: Colors.purpleAccent,
                            fontSize: 10,
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget buildDescriptionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF11182B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'About This Run',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            event.description,
            style: const TextStyle(color: Colors.white70, height: 1.5),
          ),
          if (event.tags.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('Tags', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: event.tags.map((tag) {
                return Chip(label: Text(tag));
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget buildBottomAction() {
    String label;
    IconData icon;
    VoidCallback? onPressed;

    if (isOrganizer) {
      label = 'Delete Event';
      icon = Icons.delete_outline;
      onPressed = isProcessing ? null : deleteEvent;
    } else if (hasJoined) {
      label = 'Leave Event';
      icon = Icons.logout;
      onPressed = isProcessing ? null : leaveEvent;
    } else {
      label = event.isFull
          ? 'Event Full'
          : event.isPast
          ? 'Event Completed'
          : 'Join Run';

      icon = Icons.group_add_outlined;

      onPressed = isProcessing || !event.hasAvailableSlot ? null : joinEvent;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: const BoxDecoration(
        color: Color(0xFF0D1324),
        boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 12)],
      ),
      child: SafeArea(
        top: false,
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: isProcessing
              ? const SizedBox(
                  width: 19,
                  height: 19,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(icon),
          label: Text(isProcessing ? 'Processing...' : label),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Event Details'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          buildHeroCard(),
          const SizedBox(height: 18),
          buildCountdownCard(),
          const SizedBox(height: 18),
          buildInformationCard(),
          const SizedBox(height: 22),
          buildMapCard(),
          const SizedBox(height: 22),
          buildParticipationCard(),
          const SizedBox(height: 18),
          buildDescriptionCard(),
          const SizedBox(height: 100),
        ],
      ),
      bottomNavigationBar: buildBottomAction(),
    );
  }
}
