import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../models/running_event.dart';
import '../models/running_place.dart';
import '../models/user_profile.dart';

import '../services/community_service.dart';
import '../services/running_place_service.dart';
import '../services/storage_service.dart';

class CreateEventScreen extends StatefulWidget {
  final RunningPlace? initialPlace;

  const CreateEventScreen({super.key, this.initialPlace});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final CommunityService communityService = CommunityService();

  final RunningPlaceService runningPlaceService = RunningPlaceService();

  final StorageService storage = StorageService();

  final Uuid uuid = const Uuid();

  final TextEditingController titleController = TextEditingController();

  final TextEditingController descriptionController = TextEditingController();

  final TextEditingController distanceController = TextEditingController(
    text: '5',
  );

  final TextEditingController maximumParticipantsController =
      TextEditingController(text: '10');

  UserProfile profile = UserProfile.initial();

  RunningPlace? selectedPlace;

  EventDifficulty selectedDifficulty = EventDifficulty.beginner;

  DateTime selectedDate = DateTime.now().add(const Duration(days: 1));

  TimeOfDay selectedTime = const TimeOfDay(hour: 8, minute: 0);

  final Set<String> selectedTags = {'Social'};

  bool isLoading = true;
  bool isCreating = false;

  static const List<String> availableTags = [
    'Morning',
    'Evening',
    'Social',
    'Training',
    'Beginner',
    '5K',
    '10K',
    'Trail',
    'Scenic',
    'Weekend',
  ];

  @override
  void initState() {
    super.initState();

    configureInitialPlace();
    loadProfile();
  }

  void configureInitialPlace() {
    final RunningPlace? place = widget.initialPlace;

    if (place == null) {
      return;
    }

    selectedPlace = place;

    distanceController.text = place.suggestedDistanceKm.toStringAsFixed(1);

    selectedDifficulty = difficultyFromPlace(place.difficulty);

    selectedTags.addAll(place.tags);
  }

  EventDifficulty difficultyFromPlace(String difficulty) {
    final String value = difficulty.trim().toLowerCase();

    if (value == 'advanced') {
      return EventDifficulty.advanced;
    }

    if (value == 'intermediate') {
      return EventDifficulty.intermediate;
    }

    return EventDifficulty.beginner;
  }

  Future<void> loadProfile() async {
    try {
      final UserProfile loadedProfile = await storage.loadProfile();

      if (!mounted) {
        return;
      }

      setState(() {
        profile = loadedProfile;
        isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Unable to load user profile: $error');

      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
      });

      showMessage('Unable to load profile information.');
    }
  }

  Future<void> selectRunningPlace() async {
    final RunningPlace? selected = await showModalBottomSheet<RunningPlace>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF11182B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) {
        return const _RunningPlacePicker();
      },
    );

    if (selected == null || !mounted) {
      return;
    }

    setState(() {
      selectedPlace = selected;

      distanceController.text = selected.suggestedDistanceKm.toStringAsFixed(1);

      selectedDifficulty = difficultyFromPlace(selected.difficulty);

      selectedTags.addAll(selected.tags);
    });
  }

  Future<void> selectDate() async {
    final DateTime? selected = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (selected == null || !mounted) {
      return;
    }

    setState(() {
      selectedDate = selected;
    });
  }

  Future<void> selectTime() async {
    final TimeOfDay? selected = await showTimePicker(
      context: context,
      initialTime: selectedTime,
    );

    if (selected == null || !mounted) {
      return;
    }

    setState(() {
      selectedTime = selected;
    });
  }

  Future<void> createEvent() async {
    if (isCreating) {
      return;
    }

    final String title = titleController.text.trim();

    final String description = descriptionController.text.trim();

    final double? distanceKm = double.tryParse(distanceController.text.trim());

    final int? maximumParticipants = int.tryParse(
      maximumParticipantsController.text.trim(),
    );

    if (title.isEmpty) {
      showMessage('Please enter an event title.');
      return;
    }

    final RunningPlace? place = selectedPlace;

    if (place == null) {
      showMessage('Please select a running place.');
      return;
    }

    if (distanceKm == null || distanceKm <= 0) {
      showMessage('Please enter a valid distance.');
      return;
    }

    if (maximumParticipants == null || maximumParticipants < 1) {
      showMessage('Maximum participants must be at least 1.');
      return;
    }

    final DateTime eventDateTime = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    if (eventDateTime.isBefore(DateTime.now())) {
      showMessage('The event date and time must be in the future.');
      return;
    }

    setState(() {
      isCreating = true;
    });

    final RunningEvent event = RunningEvent(
      id: uuid.v4(),

      title: title,

      description: description.isEmpty
          ? 'Community running event.'
          : description,

      location: place.fullLocation,

      latitude: place.latitude,

      longitude: place.longitude,

      dateTime: eventDateTime,

      distanceKm: distanceKm,

      difficulty: selectedDifficulty,

      organizerName: profile.name,

      participantNames: [profile.name],

      maximumParticipants: maximumParticipants,

      tags: selectedTags.toList(),

      imagePath: '',

      createdAt: DateTime.now(),
    );

    try {
      await communityService.createEvent(event);

      if (!mounted) {
        return;
      }

      Navigator.pop(context, true);
    } catch (error, stackTrace) {
      debugPrint('Unable to create running event: $error');

      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) {
        return;
      }

      setState(() {
        isCreating = false;
      });

      showMessage('Unable to create this event.');
    }
  }

  void showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.cyanAccent.withValues(alpha: 0.20),
            blurRadius: 20,
          ),
        ],
      ),
      child: const Row(
        children: [
          Icon(Icons.groups_outlined, size: 42, color: Colors.black),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Organize a Run',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Create an event and invite the RunMate community.',
                  style: TextStyle(color: Colors.black87),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPlaceSelector() {
    final RunningPlace? place = selectedPlace;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: selectRunningPlace,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF11182B),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: place == null
                ? Colors.white12
                : Colors.cyanAccent.withValues(alpha: 0.45),
          ),
        ),
        child: place == null
            ? const Row(
                children: [
                  Icon(
                    Icons.add_location_alt_outlined,
                    color: Colors.cyanAccent,
                    size: 28,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Select Running Place',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, size: 16),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.cyanAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          place.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.edit_location_alt_outlined,
                        color: Colors.white54,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${place.city}, ${place.state}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    place.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white60, height: 1.4),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        label: Text(
                          '${place.suggestedDistanceKm.toStringAsFixed(1)} km',
                        ),
                      ),
                      Chip(label: Text(place.difficulty)),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget buildScheduleSection() {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: selectDate,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF11182B),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.calendar_month, color: Colors.cyanAccent),
                  const SizedBox(height: 10),
                  const Text('Date', style: TextStyle(color: Colors.white60)),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('dd MMM yyyy').format(selectedDate),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: selectTime,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF11182B),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.access_time, color: Colors.cyanAccent),
                  const SizedBox(height: 10),
                  const Text('Time', style: TextStyle(color: Colors.white60)),
                  const SizedBox(height: 4),
                  Text(
                    selectedTime.format(context),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildDifficultySelector() {
    return Column(
      children: EventDifficulty.values.map((difficulty) {
        final bool selected = selectedDifficulty == difficulty;

        IconData icon;
        String title;
        String description;

        switch (difficulty) {
          case EventDifficulty.beginner:
            icon = Icons.directions_walk;
            title = 'Beginner';
            description = 'Easy and social pace.';
            break;

          case EventDifficulty.intermediate:
            icon = Icons.directions_run;
            title = 'Intermediate';
            description = 'Moderate pace and distance.';
            break;

          case EventDifficulty.advanced:
            icon = Icons.bolt;
            title = 'Advanced';
            description = 'Higher intensity for experienced runners.';
            break;
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              setState(() {
                selectedDifficulty = difficulty;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFF11182B),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? Colors.cyanAccent : Colors.white12,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    color: selected ? Colors.cyanAccent : Colors.white54,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          description,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected ? Colors.cyanAccent : Colors.white54,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget buildTags() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: availableTags.map((tag) {
        return FilterChip(
          label: Text(tag),
          selected: selectedTags.contains(tag),
          onSelected: (selected) {
            setState(() {
              if (selected) {
                selectedTags.add(tag);
              } else {
                selectedTags.remove(tag);
              }
            });
          },
        );
      }).toList(),
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    distanceController.dispose();
    maximumParticipantsController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Running Event'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          buildHeader(),

          const SizedBox(height: 24),

          buildSectionTitle('Event Information'),

          TextField(
            controller: titleController,
            decoration: const InputDecoration(
              labelText: 'Event Title',
              hintText: 'Example: UTAR Morning Run',
              prefixIcon: Icon(Icons.edit_outlined),
            ),
          ),

          const SizedBox(height: 14),

          TextField(
            controller: descriptionController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'Describe the running event...',
              prefixIcon: Icon(Icons.description_outlined),
            ),
          ),

          const SizedBox(height: 24),

          buildSectionTitle('Running Place'),

          buildPlaceSelector(),

          const SizedBox(height: 24),

          buildSectionTitle('Schedule'),

          buildScheduleSection(),

          const SizedBox(height: 24),

          buildSectionTitle('Run Settings'),

          TextField(
            controller: distanceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Distance (km)',
              prefixIcon: Icon(Icons.social_distance),
            ),
          ),

          const SizedBox(height: 14),

          TextField(
            controller: maximumParticipantsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Maximum Participants',
              prefixIcon: Icon(Icons.groups_outlined),
            ),
          ),

          const SizedBox(height: 24),

          buildSectionTitle('Difficulty'),

          buildDifficultySelector(),

          const SizedBox(height: 18),

          buildSectionTitle('Event Tags'),

          buildTags(),

          const SizedBox(height: 30),

          ElevatedButton.icon(
            onPressed: isCreating ? null : createEvent,
            icon: isCreating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.event_available),
            label: Text(isCreating ? 'Creating Event...' : 'Create Event'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class _RunningPlacePicker extends StatefulWidget {
  const _RunningPlacePicker();

  @override
  State<_RunningPlacePicker> createState() => _RunningPlacePickerState();
}

class _RunningPlacePickerState extends State<_RunningPlacePicker> {
  final RunningPlaceService service = RunningPlaceService();

  final TextEditingController searchController = TextEditingController();

  late List<RunningPlace> visiblePlaces;

  @override
  void initState() {
    super.initState();

    visiblePlaces = service.places;
  }

  void searchPlaces(String query) {
    setState(() {
      visiblePlaces = service.searchPlaces(query);
    });
  }

  Widget buildPlaceItem(RunningPlace place) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1324),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(15),
        leading: Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
            ),
          ),
          child: const Icon(Icons.route, color: Colors.black),
        ),
        title: Text(
          place.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${place.city}, ${place.state}\n'
            '${place.suggestedDistanceKm.toStringAsFixed(1)} km • '
            '${place.difficulty}',
          ),
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.arrow_forward_ios, size: 15),
        onTap: () {
          Navigator.pop(context, place);
        },
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.78,
        child: Column(
          children: [
            const SizedBox(height: 12),

            Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(20),
              ),
            ),

            const SizedBox(height: 18),

            const Text(
              'Select Running Place',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: searchController,
                onChanged: searchPlaces,
                decoration: InputDecoration(
                  hintText: 'Search Perak, Kampar, lake, park...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: const Color(0xFF0D1324),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            Expanded(
              child: visiblePlaces.isEmpty
                  ? const Center(child: Text('No running places found.'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      itemCount: visiblePlaces.length,
                      itemBuilder: (context, index) {
                        return buildPlaceItem(visiblePlaces[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
