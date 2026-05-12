import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum DateRangePreset {
  thisWeek,
  thisMonth,
  lastMonth,
  last3Months,
  thisYear,
  custom,
}

class DateRangePickerWidget extends StatefulWidget {
  final DateTime initialStart;
  final DateTime initialEnd;
  final ValueChanged<DateTimeRange> onRangeChanged;

  const DateRangePickerWidget({
    super.key,
    required this.initialStart,
    required this.initialEnd,
    required this.onRangeChanged,
  });

  @override
  State<DateRangePickerWidget> createState() => _DateRangePickerWidgetState();
}

class _DateRangePickerWidgetState extends State<DateRangePickerWidget> {
  late DateTime _start;
  late DateTime _end;
  DateRangePreset _preset = DateRangePreset.thisMonth;

  @override
  void initState() {
    super.initState();
    _start = widget.initialStart;
    _end = widget.initialEnd;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip('本周', DateRangePreset.thisWeek),
                    _chip('本月', DateRangePreset.thisMonth),
                    _chip('上月', DateRangePreset.lastMonth),
                    _chip('近3月', DateRangePreset.last3Months),
                    _chip('今年', DateRangePreset.thisYear),
                    _chip('自定义', DateRangePreset.custom),
                  ],
                ),
              ),
            ),
            if (_preset == DateRangePreset.custom)
              TextButton(
                onPressed: _pickCustomRange,
                child: Text(
                  '${DateFormat('MM/dd').format(_start)} - ${DateFormat('MM/dd').format(_end)}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, DateRangePreset preset) {
    final selected = _preset == preset;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => _selectPreset(preset),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  void _selectPreset(DateRangePreset preset) {
    final now = DateTime.now();
    DateTime start;
    DateTime end;

    switch (preset) {
      case DateRangePreset.thisWeek:
        final weekday = now.weekday;
        start = DateTime(now.year, now.month, now.day - weekday + 1);
        end = now;
      case DateRangePreset.thisMonth:
        start = DateTime(now.year, now.month, 1);
        end = now;
      case DateRangePreset.lastMonth:
        start = DateTime(now.year, now.month - 1, 1);
        end = DateTime(now.year, now.month, 0, 23, 59, 59);
      case DateRangePreset.last3Months:
        start = DateTime(now.year, now.month - 2, 1);
        end = now;
      case DateRangePreset.thisYear:
        start = DateTime(now.year, 1, 1);
        end = now;
      case DateRangePreset.custom:
        setState(() => _preset = preset);
        _pickCustomRange();
        return;
    }

    setState(() {
      _preset = preset;
      _start = start;
      _end = end;
    });
    widget.onRangeChanged(DateTimeRange(start: start, end: end));
  }

  Future<void> _pickCustomRange() async {
    final result = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _start, end: _end),
    );
    if (result != null && mounted) {
      setState(() {
        _start = result.start;
        _end = DateTime(
          result.end.year,
          result.end.month,
          result.end.day,
          23, 59, 59,
        );
      });
      widget.onRangeChanged(DateTimeRange(start: _start, end: _end));
    }
  }
}
