import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:provider/provider.dart';
import '../timeline/timeline_service.dart';
import '../timeline/memory_model.dart';
import '../timeline/collage_memory_card.dart';
import '../profile/profile_service.dart';

class CalendarTab extends StatefulWidget {
  const CalendarTab({super.key});

  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    return Consumer<TimelineService>(
      builder: (context, timelineService, _) {
        final memories = timelineService.memories;
        
        return Column(
          children: [
            // Calendar
            Card(
              margin: const EdgeInsets.all(16),
              color: const Color(0xFF1E1E1E),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: TableCalendar(
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2030, 12, 31),
                focusedDay: _focusedDay,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay;
                  });
                },
                calendarStyle: const CalendarStyle(
                  defaultTextStyle: TextStyle(color: Colors.white),
                  weekendTextStyle: TextStyle(color: Colors.white70),
                  outsideTextStyle: TextStyle(color: Colors.grey),
                  selectedDecoration: BoxDecoration(
                    color: Color(0xFFBB86FC), // Secondary Color
                    shape: BoxShape.circle,
                  ),
                  todayDecoration: BoxDecoration(
                    color: Color(0x80BB86FC),
                    shape: BoxShape.circle,
                  ),
                  markerDecoration: BoxDecoration(
                    color: Color(0xFFFFD700), // Gold dot for memories
                    shape: BoxShape.circle,
                  ),
                ),
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  leftChevronIcon: Icon(Icons.chevron_left, color: Colors.white),
                  rightChevronIcon: Icon(Icons.chevron_right, color: Colors.white),
                ),
                eventLoader: (day) {
                  return memories
                      .where((memory) => isSameDay(memory.date, day))
                      .toList();
                },
              ),
            ),

            // Selected Day Memories
            Expanded(
              child: _selectedDay == null
                  ? const Center(child: Text('Select a day to view memories', style: TextStyle(color: Colors.grey)))
                  : _buildDayMemories(timelineService, _selectedDay!),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDayMemories(TimelineService service, DateTime day) {
    final dayMemories = service.memories
        .where((m) => isSameDay(m.date, day))
        .toList();

    if (dayMemories.isEmpty) {
      return const Center(child: Text('No memories on this day', style: TextStyle(color: Colors.grey)));
    }

    // Calculate Age
    final baby = Provider.of<ProfileService>(context, listen: false).currentBaby;
    String ageString = "";
    if (baby != null) {
      final diff = dayMemories.first.date.difference(baby.birthDate);
      final days = diff.inDays;
      if (days < 30) {
        ageString = "$days days";
      } else {
        final months = (days / 30).floor();
        final remDays = days % 30;
        ageString = "$months months $remDays days";
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: CollageMemoryCard(
        memories: dayMemories,
        ageString: ageString,
      ),
    );
  }
}
