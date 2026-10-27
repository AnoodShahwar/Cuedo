import 'package:flutter/material.dart';

import '../theme.dart';

class LogView extends StatelessWidget {
  final List<String> lines;
  final String filter; // events, service or all
  final Map<String, String> names; // place id -> place name

  const LogView({
    super.key,
    required this.lines,
    required this.filter,
    required this.names,
  });

  @override
  Widget build(BuildContext context) {
    final entries = _visible(_parse(lines, names), filter);
    final shown = entries.length > 300
        ? entries.sublist(entries.length - 300)
        : entries;

    final children = <Widget>[];
    DateTime? lastDay;
    for (final e in shown.reversed) {
      final day = DateTime(e.time.year, e.time.month, e.time.day);
      if (lastDay != day) {
        children.add(_DayHeader(_dayLabel(day)));
        lastDay = day;
      }
      children.add(_EntryRow(e));
    }

    return Container(
      height: 420,
      width: double.infinity,
      decoration: BoxDecoration(
        color: cuedoBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cuedoBorder),
      ),
      child: children.isEmpty
          ? const Center(
              child: Text(
                'Nothing here yet',
                style: TextStyle(color: cuedoMuted),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              children: children,
            ),
    );
  }
}

enum _Kind { arrived, left, service, check, failed, other }

class _Dist {
  final String name;
  final int meters;
  final bool inside;
  const _Dist(this.name, this.meters, this.inside);
}

class _Entry {
  final DateTime time;
  final _Kind kind;
  final String title;
  final List<_Dist> dists = [];
  _Entry(this.time, this.kind, this.title);
}

final _distRe = RegExp(r'^dist (.+) (\d+)m (inside|outside)$');
final _accRe = RegExp(r'acc (\d+)m');
final _eventRe = RegExp(r'^(enter|exit) (.+)$');

// Turns the raw log lines into readable entries, oldest first.
List<_Entry> _parse(List<String> lines, Map<String, String> nameMap) {
  final out = <_Entry>[];
  _Entry? check; // the location check that the next "dist" lines belong to
  for (final line in lines) {
    if (line.length < 28) continue;
    final time = DateTime.tryParse(line.substring(0, 26));
    if (time == null) continue;
    final msg = line.substring(27).trim();

    final dm = _distRe.firstMatch(msg);
    if (dm != null) {
      check?.dists.add(
        _Dist(dm.group(1)!, int.parse(dm.group(2)!), dm.group(3) == 'inside'),
      );
      continue;
    }

    check = null;
    if (msg.startsWith('pos failed')) {
      out.add(_Entry(time, _Kind.failed, 'Location check failed'));
    } else if (msg.startsWith('pos ')) {
      final acc = _accRe.firstMatch(msg)?.group(1);
      final e = _Entry(
        time,
        _Kind.check,
        acc == null ? 'Location check' : 'Location check · ±$acc m',
      );
      out.add(e);
      check = e;
    } else if (msg == 'service started') {
      out.add(_Entry(time, _Kind.service, 'Watching started'));
    } else if (msg == 'service stopped') {
      out.add(_Entry(time, _Kind.service, 'Watching stopped'));
    } else if (msg == 'service alive') {
      out.add(_Entry(time, _Kind.service, 'Service alive'));
    } else if (msg.startsWith('watch ')) {
      final parts = msg.split(' ');
      final arrived = parts[1] == 'arrived';
      final label = nameMap[parts.sublist(2).join(' ')] ?? 'a deleted place';
      out.add(
        _Entry(
          time,
          arrived ? _Kind.arrived : _Kind.left,
          arrived ? 'Arrived at $label (watching)' : 'Left $label (watching)',
        ),
      );
    } else {
      final ev = _eventRe.firstMatch(msg);
      if (ev != null) {
        final label = ev
            .group(2)!
            .split(',')
            .map(
              (id) => id == 'test-place'
                  ? 'test geofence'
                  : (nameMap[id] ?? 'a deleted place'),
            )
            .join(', ');
        final arrived = ev.group(1) == 'enter';
        out.add(
          _Entry(
            time,
            arrived ? _Kind.arrived : _Kind.left,
            arrived ? 'Arrived at $label' : 'Left $label',
          ),
        );
      } else {
        out.add(_Entry(time, _Kind.other, msg));
      }
    }
  }
  return out;
}

List<_Entry> _visible(List<_Entry> all, String filter) {
  bool keep(_Entry e) {
    switch (filter) {
      case 'events':
        return e.kind == _Kind.arrived || e.kind == _Kind.left;
      case 'service':
        return e.kind == _Kind.service ||
            e.kind == _Kind.check ||
            e.kind == _Kind.failed;
      default:
        return true;
    }
  }

  return all.where(keep).toList();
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

String _distance(int meters) =>
    meters < 1000 ? '$meters m' : '${(meters / 1000).toStringAsFixed(1)} km';

class _DayHeader extends StatelessWidget {
  final String label;
  const _DayHeader(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: cuedoMuted,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(child: Divider(height: 1, color: cuedoBorder)),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  final _Entry e;
  const _EntryRow(this.e);

  @override
  Widget build(BuildContext context) {
    final strong = e.kind == _Kind.arrived || e.kind == _Kind.left;
    final dot = switch (e.kind) {
      _Kind.arrived => cuedoOk,
      _Kind.left => cuedoAccent,
      _Kind.failed => cuedoDanger,
      _ => cuedoMuted,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 66,
            child: Text(
              _clock(e.time),
              style: const TextStyle(fontSize: 12, color: cuedoMuted),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(top: 5),
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.title,
                  style: TextStyle(
                    fontSize: strong ? 15 : 13,
                    fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
                    color: strong
                        ? cuedoInk
                        : e.kind == _Kind.failed
                        ? cuedoDanger
                        : cuedoMuted,
                  ),
                ),
                if (e.dists.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [for (final d in e.dists) _DistChip(d)],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DistChip extends StatelessWidget {
  final _Dist d;
  const _DistChip(this.d);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: d.inside ? cuedoOkTint : cuedoRaised,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        d.inside
            ? '${d.name} · ${_distance(d.meters)} · inside'
            : '${d.name} · ${_distance(d.meters)}',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: d.inside ? cuedoOk : const Color(0xFFC4CCDB),
        ),
      ),
    );
  }
}
