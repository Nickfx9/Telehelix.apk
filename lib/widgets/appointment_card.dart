import 'package:flutter/material.dart';

// Appointment card widget for AfyaConnect
// - Search bar with realtime suggestions (local filtering)
// - Quick filters (specialty / available now)
// - Doctor suggestion cards
// - Selected doctor details
// - Date picker (next 7 days)
// - Time slot chips
// - Consultation type toggle (Video / Chat / In-person)
// - Fee & insurance summary
// - Instant consult (when available) + Confirm booking button
//
// TODO: Replace local mock data with your API calls (search, availability, booking)

enum ConsultationType { video, chat, inPerson }

class Doctor {
  final String id;
  final String name;
  final String specialty;
  final String photoUrl;
  final double rating;
  final bool isVerified;
  final bool availableNow;
  final int fee; // currency units
  final List<String> languages;
  final List<String> availableTimes; // e.g. ["09:00", "09:30"]

  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.photoUrl,
    required this.rating,
    required this.isVerified,
    required this.availableNow,
    required this.fee,
    required this.languages,
    required this.availableTimes,
  });
}

class Booking {
  final Doctor doctor;
  final DateTime date;
  final String time;
  final ConsultationType type;
  final bool insuranceUsed;

  Booking({
    required this.doctor,
    required this.date,
    required this.time,
    required this.type,
    required this.insuranceUsed,
  });

  @override
  String toString() {
    return '${doctor.name} - ${type.name} on ${date.toIso8601String().split('T').first} at $time';
  }
}

class AppointmentCard extends StatefulWidget {
  final List<Doctor> doctors;
  final void Function(Booking booking)? onBook;

  const AppointmentCard({Key? key, required this.doctors, this.onBook})
    : super(key: key);

  @override
  State<AppointmentCard> createState() => _AppointmentCardState();
}

class _AppointmentCardState extends State<AppointmentCard> {
  String _search = '';
  List<Doctor> _filtered = [];
  Doctor? _selectedDoctor;

  // next 7 days
  late final List<DateTime> _next7Days;
  late DateTime _selectedDate;
  String? _selectedTime;
  ConsultationType _consultationType = ConsultationType.video;
  bool _useInsurance = false;

  // Quick filter state
  String? _activeSpecialtyFilter;
  bool _filterAvailableNow = false;

  @override
  void initState() {
    super.initState();
    _filtered = widget.doctors;
    _next7Days = List.generate(7, (i) => DateTime.now().add(Duration(days: i)));
    _selectedDate = _next7Days.first;
  }

  void _runFilter(String q) {
    q = q.trim().toLowerCase();
    setState(() {
      _search = q;
      _filtered = widget.doctors.where((d) {
        final matchesQuery =
            q.isEmpty ||
            d.name.toLowerCase().contains(q) ||
            d.specialty.toLowerCase().contains(q) ||
            d.languages.any((l) => l.toLowerCase().contains(q));
        final matchesSpecialty =
            _activeSpecialtyFilter == null ||
            d.specialty == _activeSpecialtyFilter;
        final matchesAvailable = !_filterAvailableNow || d.availableNow;
        return matchesQuery && matchesSpecialty && matchesAvailable;
      }).toList();
    });
  }

  void _selectDoctor(Doctor doc) {
    setState(() {
      _selectedDoctor = doc;
      // set default time if available
      _selectedTime = doc.availableTimes.isNotEmpty
          ? doc.availableTimes.first
          : null;
    });
  }

  void _confirmBooking(BuildContext context, {bool instant = false}) {
    if (_selectedDoctor == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a doctor')));
      return;
    }

    final time = instant ? 'Now' : (_selectedTime ?? '');
    if (!instant && (time.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a time slot')),
      );
      return;
    }

    final booking = Booking(
      doctor: _selectedDoctor!,
      date: _selectedDate,
      time: time,
      type: _consultationType,
      insuranceUsed: _useInsurance,
    );

    // Trigger callback to parent so it can call API / navigate
    widget.onBook?.call(booking);

    // Local UX: show confirmation / navigate
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Booked: ${booking.toString()}')));

    // Optionally clear selection or keep it
    // setState(() { _selectedDoctor = null; _selectedTime = null; });
  }

  // Helper: format short weekday and day
  String _weekdayShort(DateTime d) {
    const names = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return names[d.weekday % 7];
  }

  String _dayNumber(DateTime d) => d.day.toString();

  @override
  Widget build(BuildContext context) {
    final primary = const Color(0xFF007AFF);
    final green = const Color(0xFF34C759);

    // derive specialties for quick filters
    final specialties = widget.doctors.map((d) => d.specialty).toSet().toList();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Title + search
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Book an Appointment',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                TextButton.icon(
                  onPressed: () {
                    // optional: open full search screen
                  },
                  icon: const Icon(Icons.search),
                  label: const Text('Search'),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Search field
            TextField(
              decoration: InputDecoration(
                hintText: 'Search doctor or specialty',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => _runFilter(''),
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => _runFilter(v),
            ),

            const SizedBox(height: 10),

            // Quick filters: specialties + Available Now
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _activeSpecialtyFilter == null,
                    onSelected: (_) {
                      setState(() => _activeSpecialtyFilter = null);
                      _runFilter(_search);
                    },
                  ),
                  const SizedBox(width: 8),
                  ...specialties.map((s) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(s),
                        selected: _activeSpecialtyFilter == s,
                        onSelected: (_) {
                          setState(() => _activeSpecialtyFilter = s);
                          _runFilter(_search);
                        },
                      ),
                    );
                  }).toList(),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Available now'),
                    selected: _filterAvailableNow,
                    onSelected: (v) {
                      setState(() => _filterAvailableNow = v);
                      _runFilter(_search);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Either suggestions list or selected doctor details
            if (_selectedDoctor == null)
              _buildSuggestionsList(primary)
            else
              _buildSelectedDoctorSection(primary, green),

            const SizedBox(height: 12),

            // Appointment controls (only when doctor selected)
            if (_selectedDoctor != null) ...[
              const Divider(),
              const SizedBox(height: 8),

              // Date picker (next 7 days)
              SizedBox(
                height: 72,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _next7Days.length,
                  itemBuilder: (context, i) {
                    final d = _next7Days[i];
                    final selected =
                        d.year == _selectedDate.year &&
                        d.month == _selectedDate.month &&
                        d.day == _selectedDate.day;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedDate = d),
                      child: Container(
                        width: 68,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: selected ? primary : Colors.grey[100],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _weekdayShort(d),
                              style: TextStyle(
                                color: selected ? Colors.white : Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _dayNumber(d),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: selected ? Colors.white : Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),

              // Time slots
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (_selectedDoctor?.availableTimes ?? []).map((t) {
                  final chosen = _selectedTime == t;
                  return ChoiceChip(
                    label: Text(t),
                    selected: chosen,
                    onSelected: (_) => setState(() => _selectedTime = t),
                  );
                }).toList(),
              ),

              const SizedBox(height: 12),

              // Consultation type toggles
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Video'),
                      selected: _consultationType == ConsultationType.video,
                      onSelected: (_) => setState(
                        () => _consultationType = ConsultationType.video,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Chat'),
                      selected: _consultationType == ConsultationType.chat,
                      onSelected: (_) => setState(
                        () => _consultationType = ConsultationType.chat,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('In person'),
                      selected: _consultationType == ConsultationType.inPerson,
                      onSelected: (_) => setState(
                        () => _consultationType = ConsultationType.inPerson,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Fee & insurance
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Fee', style: TextStyle(color: Colors.grey[600])),
                      const SizedBox(height: 4),
                      Text(
                        'KES ${_selectedDoctor!.fee}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Checkbox(
                        value: _useInsurance,
                        onChanged: (v) =>
                            setState(() => _useInsurance = v ?? false),
                      ),
                      const Text('Use insurance'),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Buttons: Instant consult if available + Confirm
              Row(
                children: [
                  if (_selectedDoctor!.availableNow)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            _confirmBooking(context, instant: true),
                        child: const Text('Instant Consult'),
                      ),
                    ),
                  if (_selectedDoctor!.availableNow) const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: green,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => _confirmBooking(context, instant: false),
                      child: const Text(
                        'Confirm Booking',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionsList(Color primary) {
    if (_filtered.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'No doctors found',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    // Show a horizontal list of doctor suggestion cards
    return SizedBox(
      height: 140,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _filtered.length,
        itemBuilder: (context, i) {
          final d = _filtered[i];
          return GestureDetector(
            onTap: () => _selectDoctor(d),
            child: Container(
              width: 260,
              margin: EdgeInsets.only(right: 12),
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
                border: Border.all(
                  color: d.availableNow ? primary : Colors.grey[200]!,
                  width: d.availableNow ? 1.2 : 1,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundImage: d.photoUrl.isNotEmpty
                        ? NetworkImage(d.photoUrl)
                        : null,
                    child: d.photoUrl.isEmpty
                        ? Text(
                            d.name
                                .split(' ')
                                .map((s) => s.isNotEmpty ? s[0] : '')
                                .take(2)
                                .join(),
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                d.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (d.isVerified)
                              Icon(
                                Icons.check_circle,
                                color: Colors.blueAccent,
                                size: 16,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          d.specialty,
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.star,
                              size: 14,
                              color: Colors.orangeAccent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              d.rating.toString(),
                              style: TextStyle(fontSize: 12),
                            ),
                            const SizedBox(width: 8),
                            if (d.availableNow)
                              Row(
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 8,
                                    color: Colors.green,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Available',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'KES ${d.fee}',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSelectedDoctorSection(Color primary, Color green) {
    final d = _selectedDoctor!;
    return Row(
      children: [
        CircleAvatar(
          radius: 36,
          backgroundImage: d.photoUrl.isNotEmpty
              ? NetworkImage(d.photoUrl)
              : null,
          child: d.photoUrl.isEmpty
              ? Text(
                  d.name
                      .split(' ')
                      .map((s) => s.isNotEmpty ? s[0] : '')
                      .take(2)
                      .join(),
                )
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      d.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  if (d.isVerified)
                    Icon(Icons.verified, color: primary, size: 18),
                ],
              ),
              const SizedBox(height: 4),
              Text(d.specialty, style: TextStyle(color: Colors.grey[700])),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.star, size: 16, color: Colors.orangeAccent),
                  const SizedBox(width: 6),
                  Text(d.rating.toString()),
                  const SizedBox(width: 10),
                  if (d.availableNow)
                    Row(
                      children: [
                        Icon(Icons.circle, size: 9, color: green),
                        const SizedBox(width: 6),
                        Text('Available now', style: TextStyle(color: green)),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ----------------------
// Example mock data (for local testing)
// Remove or replace with your API-driven data
// ----------------------

const sampleDoctors = [
  Doctor(
    id: 'd1',
    name: 'Dr. Amina Mwangi',
    specialty: 'Dermatologist',
    photoUrl: '',
    rating: 4.8,
    isVerified: true,
    availableNow: true,
    fee: 1500,
    languages: ['English', 'Kiswahili'],
    availableTimes: ['09:00', '09:30', '10:00', '14:00', '15:30'],
  ),
  Doctor(
    id: 'd2',
    name: 'Dr. John Otieno',
    specialty: 'General Practitioner',
    photoUrl: '',
    rating: 4.6,
    isVerified: true,
    availableNow: false,
    fee: 1200,
    languages: ['English'],
    availableTimes: ['11:00', '11:30', '16:00'],
  ),
  Doctor(
    id: 'd3',
    name: 'Dr. Sara Njeri',
    specialty: 'Pediatrician',
    photoUrl: '',
    rating: 4.9,
    isVerified: false,
    availableNow: true,
    fee: 1800,
    languages: ['English', 'Kiswahili'],
    availableTimes: ['08:30', '09:00', '13:00', '15:00'],
  ),
];
