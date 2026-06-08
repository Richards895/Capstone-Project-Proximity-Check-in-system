import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'api.dart';
import 'main.dart' show formatReadableDate;
import 'proxicheck_theme.dart';

class CheckInHistoryPage extends StatefulWidget {
  const CheckInHistoryPage({super.key, required this.api});

  final Api api;

  @override
  State<CheckInHistoryPage> createState() => _CheckInHistoryPageState();
}

class _CheckInHistoryPageState extends State<CheckInHistoryPage> {
  bool loading = true;
  String error = '';
  List<CheckInRecord> records = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final data = await widget.api.getMyCheckins(limit: 100);
      final parsed = data
          .whereType<Map>()
          .map((item) =>
              CheckInRecord.fromJson(Map<String, dynamic>.from(item)))
          .toList();

      if (!mounted) return;

      setState(() {
        records = parsed;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString().replaceFirst('Exception: ', '');
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Check-ins'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: records.isEmpty && error.isEmpty
                    ? const _EmptyHistory()
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        children: [
                          if (error.isNotEmpty)
                            _ErrorBox(message: error, onRetry: _load)
                          else ...[
                            _SummaryCard(records: records),
                            const SizedBox(height: 14),
                            ...records.map(
                              (record) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _HistoryCard(record: record),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
      ),
    );
  }
}

class CheckInRecord {
  CheckInRecord({
    required this.sessionName,
    required this.locationName,
    required this.beaconId,
    required this.status,
    required this.timestamp,
    required this.sessionId,
  });

  final String sessionName;
  final String locationName;
  final String beaconId;
  final String status;
  final DateTime? timestamp;
  final String sessionId;

  factory CheckInRecord.fromJson(Map<String, dynamic> json) {
    final rawTime = json['timestamp']?.toString();
    return CheckInRecord(
      sessionName: json['session_name']?.toString() ?? 'Unknown Session',
      locationName: json['location_name']?.toString() ?? 'Unknown Location',
      beaconId: json['beacon_id']?.toString() ?? '—',
      status: json['status']?.toString() ?? 'Present',
      timestamp:
          rawTime == null ? null : DateTime.tryParse(rawTime)?.toLocal(),
      sessionId: json['session_id']?.toString() ?? '',
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.records});

  final List<CheckInRecord> records;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayCount = records.where((record) {
      final t = record.timestamp;
      return t != null &&
          t.year == today.year &&
          t.month == today.month &&
          t.day == today.day;
    }).length;

    final lateCount = records
        .where((record) => record.status.toLowerCase() == 'late')
        .length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _MiniMetric(
                label: 'TODAY',
                value: '$todayCount',
                color: ProxiColors.accentBlue,
              ),
            ),
            Expanded(
              child: _MiniMetric(
                label: 'TOTAL',
                value: '${records.length}',
                color: ProxiColors.accentEmerald,
              ),
            ),
            Expanded(
              child: _MiniMetric(
                label: 'LATE',
                value: '$lateCount',
                color: ProxiColors.accentAmber,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.spaceMono(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.spaceMono(
            color: ProxiColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.record});

  final CheckInRecord record;

  Color get _statusColor {
    switch (record.status.toLowerCase()) {
      case 'late':
        return ProxiColors.accentAmber;
      case 'review':
        return ProxiColors.accentViolet;
      case 'rejected':
        return ProxiColors.accentRed;
      default:
        return ProxiColors.accentEmerald;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = record.timestamp;
    final timeText = t == null
        ? 'Unknown time'
        : '${formatReadableDate(t)} • ${TimeOfDay.fromDateTime(t).format(context)}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    record.sessionName,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: ProxiColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    record.status,
                    style: GoogleFonts.spaceMono(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _HistoryDetail(label: 'Location', value: record.locationName),
            _HistoryDetail(label: 'Time', value: timeText),
          ],
        ),
      ),
    );
  }
}

class _HistoryDetail extends StatelessWidget {
  const _HistoryDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: GoogleFonts.spaceMono(
                fontSize: 11,
                color: ProxiColors.textMuted,
                letterSpacing: 0.4,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: ProxiColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            const Icon(Icons.error_outline,
                color: ProxiColors.accentRed, size: 36),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(color: ProxiColors.textSecondary),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 120),
        Icon(
          Icons.history,
          size: 64,
          color: ProxiColors.textMuted.withValues(alpha: 0.45),
        ),
        const SizedBox(height: 14),
        Text(
          'No check-ins yet',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            color: ProxiColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Your successful check-ins will appear here after they are recorded.',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(color: ProxiColors.textMuted),
        ),
      ],
    );
  }
}