import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

const campusWeekdays = <String>['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'];

/// Returns a Monday-first index for supported French weekday names, or -1.
int weekdayIndex(String? day) {
  final normalized = (day ?? '').trim().toLowerCase();
  for (var i = 0; i < campusWeekdays.length; i++) {
    if (normalized.startsWith(campusWeekdays[i].toLowerCase())) return i;
  }
  final numeric = int.tryParse(normalized);
  if (numeric != null && numeric >= 1 && numeric <= 7) return numeric - 1;
  return -1;
}

int parseTimeMinutes(dynamic raw) {
  if (raw is DateTime) return raw.hour * 60 + raw.minute;
  final value = raw?.toString().trim().toLowerCase() ?? '';
  final match = RegExp(r'(\d{1,2})\s*(?::|h|\.)\s*(\d{2})').firstMatch(value);
  if (match == null) return 9999;
  final hour = int.tryParse(match.group(1)!) ?? 99;
  final minute = int.tryParse(match.group(2)!) ?? 99;
  return hour < 24 && minute < 60 ? hour * 60 + minute : 9999;
}

Map<String, dynamic> extractScheduleSlot(Map<String, dynamic> data) {
  dynamic first(List<String> keys) {
    for (final key in keys) {
      if (data[key] != null) return data[key];
    }
    return null;
  }

  final range = (first(['timeRange', 'schedule', 'time']) ?? '').toString();
  final matches = RegExp(r'\d{1,2}\s*(?::|h|\.)\s*\d{2}')
      .allMatches(range)
      .map((match) => match.group(0)!)
      .toList();
  final start = first(['startsAt', 'startTime', 'start']) ?? (matches.isNotEmpty ? matches.first : null);
  final end = first(['endsAt', 'endTime', 'end']) ?? (matches.length > 1 ? matches[1] : null);
  return {
    'startsAt': start?.toString() ?? '',
    'endsAt': end?.toString() ?? '',
    'startMinutes': parseTimeMinutes(start),
    'endMinutes': parseTimeMinutes(end),
    'timeRange': range,
  };
}

Map<String, dynamic> computeScheduleSummary(List<Map<String, dynamic>> items) {
  final courses = <String>{};
  final rooms = <String>{};
  final editions = <String>{};
  var minutes = 0;
  for (final data in items) {
    final code = (data['courseCode'] ?? data['code'] ?? data['courseId'] ?? '').toString();
    if (code.isNotEmpty) courses.add(code);
    final room = (data['classroom'] ?? data['classroomName'] ?? data['room'] ?? '').toString();
    if (room.isNotEmpty) rooms.add(room);
    final year = (data['academicYear'] ?? data['year'] ?? '').toString();
    final semester = (data['semester'] ?? '').toString();
    if (year.isNotEmpty || semester.isNotEmpty) {
      editions.add([year, semester].where((value) => value.isNotEmpty).join(' · '));
    }
    final slot = extractScheduleSlot(data);
    final start = slot['startMinutes'] as int;
    final end = slot['endMinutes'] as int;
    if (start != 9999 && end != 9999 && end > start) minutes += end - start;
  }
  return {
    'sessions': items.length,
    'courses': courses.length,
    'rooms': rooms.length,
    'hours': (minutes / 60).toStringAsFixed(1),
    'editions': editions.toList()..sort(),
  };
}

Color _accent(Map<String, dynamic> data) => switch ((data['type'] ?? '').toString().toUpperCase()) {
      'TD' => AppColors.teal,
      'TP' => AppColors.purple,
      _ => AppColors.primaryBlue,
    };

String _value(Map<String, dynamic> data, List<String> keys, [String fallback = '']) {
  for (final key in keys) {
    final value = data[key];
    if (value != null && value.toString().trim().isNotEmpty) return value.toString();
  }
  return fallback;
}

class ScheduleStatsBanner extends StatelessWidget {
  const ScheduleStatsBanner({super.key, required this.items});
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    final summary = computeScheduleSummary(items);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        _stat(context, 'Séances', '${summary['sessions']}'),
        _stat(context, 'Heures/sem.', '${summary['hours']} h'),
        _stat(context, 'UE', '${summary['courses']}'),
        _stat(context, 'Salles', '${summary['rooms']}'),
        for (final edition in summary['editions'] as List<String>) _stat(context, 'Édition', edition),
      ]),
    );
  }

  Widget _stat(BuildContext context, String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceMuted : AppColors.primary50,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text('$label  $value', style: TextStyle(
        color: isDark ? const Color(0xFF93C5FD) : AppColors.primaryBlue,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      )),
    );
  }
}

class ScheduleDayPillsBar extends StatelessWidget {
  const ScheduleDayPillsBar({super.key, required this.items, required this.selected, required this.onSelected});
  final List<Map<String, dynamic>> items;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasSunday = items.any((data) => weekdayIndex(data['day']?.toString()) == 6);
    final days = campusWeekdays.take(hasSunday ? 7 : 6).toList();
    final labels = ['Tous', 'Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', if (hasSunday) 'Dim'];
    final fullNames = ['Tous', ...days];
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final name = fullNames[index];
          final count = name == 'Tous'
              ? items.length
              : items.where((data) => weekdayIndex(data['day']?.toString()) == days.indexOf(name)).length;
          final active = selected == name;
          final today = name != 'Tous' && days.indexOf(name) == DateTime.now().weekday - 1;
          return ChoiceChip(
            label: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(labels[index]),
              const SizedBox(width: 5),
              Text('$count', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
            ]),
            selected: active,
            onSelected: (_) => onSelected(name),
            selectedColor: isDark ? const Color(0xFF1D4ED8) : AppColors.primaryBlue,
            backgroundColor: isDark ? AppColors.darkSurfaceMuted : AppColors.cardWhite,
            labelStyle: TextStyle(
              color: active ? Colors.white : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            side: BorderSide(
              color: today ? (isDark ? AppColors.tealLight : AppColors.teal) : (isDark ? AppColors.darkBorder : AppColors.inputBorder),
              width: today ? 1.5 : 1,
            ),
          );
        },
      ),
    );
  }
}

class ScheduleSessionCard extends StatelessWidget {
  const ScheduleSessionCard({super.key, required this.data, this.onTap});
  final Map<String, dynamic> data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _accent(data);
    final slot = extractScheduleSlot(data);
    final code = _value(data, ['courseCode', 'code'], 'UE');
    final name = _value(data, ['courseName', 'title']);
    final scope = [
      _value(data, ['facultyCode', 'facultyId']).toUpperCase(),
      _value(data, ['programCode', 'programId']).toUpperCase(),
      _value(data, ['level']).toUpperCase(),
    ].where((part) => part.isNotEmpty).join(' · ');
    final edition = _value(data, ['academicYear', 'year']);
    return Card(
      color: isDark ? AppColors.darkSurface : AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.inputBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Row(children: [
          Container(width: 4, height: 130, color: data['isOptional'] == true ? AppColors.amberLight : accent),
          Expanded(child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 7, runSpacing: 6, children: [
                _tag(context, '${slot['startsAt']}–${slot['endsAt']}', accent),
                _tag(context, _value(data, ['type'], 'CM').toUpperCase(), accent),
                if (data['isOptional'] == true) _tag(context, 'OPTIONNELLE', AppColors.amber),
              ]),
              const SizedBox(height: 10),
              Text('$code · $name', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary)),
              const SizedBox(height: 7),
              _detailLine(context, Icons.room_outlined, _value(data, ['classroom', 'classroomName', 'room'], 'Salle à confirmer')),
              _detailLine(context, Icons.person_outline, _value(data, ['teachers', 'teacherName', 'teacher'], 'Enseignant à confirmer')),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                if (_value(data, ['group']).isNotEmpty) _tag(context, _value(data, ['group']), AppColors.teal),
                if (scope.isNotEmpty) _tag(context, scope, AppColors.purple),
                if (edition.isNotEmpty) _tag(context, [edition, _value(data, ['semester'])].where((v) => v.isNotEmpty).join(' · '), AppColors.primaryBlue),
              ]),
            ]),
          )),
        ]),
      ),
    );
  }

  Widget _detailLine(BuildContext context, IconData icon, String value) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(children: [
      Icon(icon, size: 15, color: dark ? AppColors.darkTextMuted : AppColors.textMuted),
      const SizedBox(width: 5),
      Expanded(child: Text(value, style: TextStyle(fontSize: 12, color: dark ? AppColors.darkTextSecondary : AppColors.textSecondary))),
    ]);
  }
}

Widget _tag(BuildContext context, String text, Color color) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final foreground = dark ? switch (color) {
    AppColors.teal => AppColors.tealLight,
    AppColors.purple => AppColors.purpleLight,
    AppColors.amber => AppColors.amberLight,
    _ => const Color(0xFF93C5FD),
  } : color;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(color: color.withValues(alpha: dark ? .18 : .10), borderRadius: BorderRadius.circular(999)),
    child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: foreground, fontFeatures: const [FontFeature.tabularFigures()])),
  );
}

class WeeklyTimetableTable extends StatelessWidget {
  const WeeklyTimetableTable({super.key, required this.items, this.onTap});
  final List<Map<String, dynamic>> items;
  final ValueChanged<Map<String, dynamic>>? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final slots = <String>{};
    for (final data in items) {
      final slot = extractScheduleSlot(data);
      if ((slot['startsAt'] as String).isNotEmpty) slots.add('${slot['startsAt']}–${slot['endsAt']}');
    }
    final orderedSlots = slots.toList()..sort((a, b) => parseTimeMinutes(a).compareTo(parseTimeMinutes(b)));
    final days = campusWeekdays.take(items.any((d) => weekdayIndex(d['day']?.toString()) == 6) ? 7 : 6).toList();
    final header = dark ? AppColors.darkSurfaceMuted : AppColors.primary50;
    final foreground = dark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: uniClearance),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultColumnWidth: const FixedColumnWidth(176),
          border: TableBorder.all(color: dark ? AppColors.darkBorder : AppColors.inputBorder, borderRadius: BorderRadius.circular(10)),
          children: [
            TableRow(decoration: BoxDecoration(color: header), children: [
              _cell(Text('Horaire', style: TextStyle(fontWeight: FontWeight.w700, color: foreground))),
              for (final day in days) _cell(Text(day, style: TextStyle(fontWeight: FontWeight.w700, color: foreground))),
            ]),
            for (final slot in orderedSlots)
              TableRow(children: [
                _cell(Text(slot, style: TextStyle(fontFeatures: const [FontFeature.tabularFigures()], color: foreground))),
                for (final day in days)
                  _cell(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final data in items.where((item) {
                      final current = extractScheduleSlot(item);
                      return weekdayIndex(item['day']?.toString()) == days.indexOf(day) && '${current['startsAt']}–${current['endsAt']}' == slot;
                    })) _tile(context, data),
                  ])),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _cell(Widget child) => Padding(padding: const EdgeInsets.all(5), child: child);

  Widget _tile(BuildContext context, Map<String, dynamic> data) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = _accent(data);
    final scope = [data['facultyId'], data['programId'], data['level']]
        .where((value) => value != null && value.toString().trim().isNotEmpty)
        .map((value) => value.toString().toUpperCase())
        .join('/');
    return InkWell(
      onTap: () => onTap?.call(data),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(color: accent.withValues(alpha: dark ? .18 : .10), borderRadius: BorderRadius.circular(8)),
        child: Row(children: [
          Container(width: 3, height: 34, color: accent),
          const SizedBox(width: 6),
          Expanded(child: Text(
            '${_value(data, ['courseCode', 'code'])} · ${_value(data, ['type'])}\n${_value(data, ['classroom', 'room'])} · $scope',
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: dark ? _tagForeground(accent) : accent, fontWeight: FontWeight.w600),
          )),
        ]),
      ),
    );
  }

  Color _tagForeground(Color color) => color == AppColors.teal ? AppColors.tealLight : color == AppColors.purple ? AppColors.purpleLight : const Color(0xFF93C5FD);
}
