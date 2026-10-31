import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../data/database.dart';
import '../logic/activity_parser.dart';
import '../theme.dart';

class ActivityScreen extends StatefulWidget {
  /// Changes whenever the tab is opened, so the list reloads.
  final int tick;
  const ActivityScreen({super.key, this.tick = 0});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  List<ActivityItem> _items = const [];
  bool _loaded = false;
  bool _todayOnly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ActivityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tick != widget.tick) _load();
  }

  Future<void> _load() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/geofence_log.txt');
    final lines = await file.exists() ? await file.readAsLines() : <String>[];
    final places = await db.allPlaces();
    final info = {
      for (final p in places)
        p.id: PlaceInfo(p.name, onArrive: p.onArrive, onLeave: p.onLeave),
    };
    if (!mounted) return;
    setState(() {
      _items = parseActivity(lines, info);
      _loaded = true;
    });
  }

  List<ActivityItem> get _visible {
    final now = DateTime.now();
    final cutoff = _todayOnly
        ? DateTime(now.year, now.month, now.day)
        : now.subtract(const Duration(days: 7));
    return _items.where((i) => i.time.isAfter(cutoff)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _visible;
    final children = <Widget>[
      Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: const Text('Today'),
            selected: _todayOnly,
            onSelected: (_) => setState(() => _todayOnly = true),
          ),
          ChoiceChip(
            label: const Text('This week'),
            selected: !_todayOnly,
            onSelected: (_) => setState(() => _todayOnly = false),
          ),
        ],
      ),
      const SizedBox(height: 16),
    ];

    if (_loaded && items.isEmpty) {
      children.add(
        const Padding(
          padding: EdgeInsets.only(top: 48),
          child: Column(
            children: [
              Icon(Icons.history, size: 56, color: cuedoAccent),
              SizedBox(height: 12),
              Text(
                'No activity yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: cuedoInk,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Arrivals and departures show up here.',
                style: TextStyle(color: cuedoMuted),
              ),
            ],
          ),
        ),
      );
    }

    DateTime? lastDay;
    for (final i in items) {
      final day = DateTime(i.time.year, i.time.month, i.time.day);
      if (lastDay != day) {
        children.add(_DayHeader(_dayLabel(day)));
        lastDay = day;
      }
      children.add(_EntryCard(i));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: children,
        ),
      ),
    );
  }
}

String _clock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
}

String _dayLabel(DateTime day) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(day).inDays;
  final base =
      '${weekdays[day.weekday - 1]}, ${months[day.month - 1]} ${day.day}';
  if (diff == 0) return 'Today · $base';
  if (diff == 1) return 'Yesterday · $base';
  return base;
}

class _DayHeader extends StatelessWidget {
  final String label;
  const _DayHeader(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: cuedoMuted,
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  final ActivityItem item;
  const _EntryCard(this.item);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cuedoSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cuedoBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: item.arrived ? cuedoAccentTint : cuedoRaised,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                item.arrived ? Icons.arrow_forward : Icons.arrow_back,
                color: item.arrived ? cuedoAccent : const Color(0xFFC4CCDB),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.arrived
                        ? 'Arrived at ${item.placeName}'
                        : 'Left ${item.placeName}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: cuedoInk,
                    ),
                  ),
                  Text(
                    item.source == ActivitySource.watching
                        ? 'Watching'
                        : 'Geofence',
                    style: const TextStyle(fontSize: 13, color: cuedoMuted),
                  ),
                ],
              ),
            ),
            Text(
              _clock(item.time),
              style: const TextStyle(fontSize: 13, color: cuedoMuted),
            ),
          ],
        ),
      ),
    );
  }
}
