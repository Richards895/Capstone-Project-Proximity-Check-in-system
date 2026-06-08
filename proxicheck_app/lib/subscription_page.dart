import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'api.dart';
import 'main.dart' show formatReadableDateShort;
import 'proxicheck_theme.dart';

class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({
    super.key,
    required this.api,
    required this.onContinue,
    this.onLogout,
    this.mustSubscribeBeforeContinue = false,
  });

  final Api api;
  final Future<void> Function() onContinue;
  final Future<void> Function()? onLogout;
  final bool mustSubscribeBeforeContinue;

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  bool loading = true;
  bool saving = false;
  String error = '';

  List<SessionOption> options = [];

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
      final data = await widget.api.getAvailableSessions();

      final oneTime = (data['one_time'] as List<dynamic>? ?? [])
          .map((item) => SessionOption.fromJson(
                item as Map<String, dynamic>,
                forcedType: 'one-time',
              ))
          .toList();

      final recurring = (data['recurring'] as List<dynamic>? ?? [])
          .map((item) => SessionOption.fromJson(
                item as Map<String, dynamic>,
                forcedType: 'recurring',
              ))
          .toList();

      if (!mounted) return;

      setState(() {
        options = [...recurring, ...oneTime];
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

  int get subscribedCount => options.where((s) => s.subscribed).length;

  Future<void> _toggleSubscription(SessionOption option) async {
    setState(() => saving = true);

    try {
      if (option.subscribed) {
        await widget.api.unsubscribeFromSession(
          scheduleId: option.scheduleId,
          scheduleType: option.scheduleType,
        );
      } else {
        await widget.api.subscribeToSession(
          scheduleId: option.scheduleId,
          scheduleType: option.scheduleType,
        );
      }

      if (!mounted) return;

      setState(() {
        option.subscribed = !option.subscribed;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            option.subscribed
                ? 'Subscribed to ${option.sessionName}'
                : 'Unsubscribed from ${option.sessionName}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _continue() async {
    if (widget.mustSubscribeBeforeContinue && subscribedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Subscribe to at least one session before scanning.'),
        ),
      );
      return;
    }

    await widget.onContinue();
  }

  @override
  Widget build(BuildContext context) {
    final canContinue =
        !widget.mustSubscribeBeforeContinue || subscribedCount > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Sessions'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loading || saving ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
          if (widget.onLogout != null)
            IconButton(
              tooltip: 'Logout',
              onPressed: saving ? null : widget.onLogout,
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HeaderCard(
                      subscribedCount: subscribedCount,
                      totalCount: options.length,
                    ),
                    const SizedBox(height: 12),
                    if (error.isNotEmpty)
                      _ErrorBox(message: error, onRetry: _load)
                    else if (options.isEmpty)
                      const Expanded(
                        child: Center(
                          child: _EmptyBox(),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.separated(
                          itemCount: options.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final option = options[index];

                            return _SessionCard(
                              option: option,
                              busy: saving,
                              onToggle: () => _toggleSubscription(option),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: canContinue && !saving ? _continue : null,
                        icon: const Icon(Icons.sensors),
                        label: Text(
                          subscribedCount == 0
                              ? 'Subscribe to Start Scanning'
                              : 'Continue to Scanner',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.subscribedCount,
    required this.totalCount,
  });

  final int subscribedCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: ProxiColors.accentBlueSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.event_available_outlined,
                color: ProxiColors.accentBlue,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Subscribe to your check-in sessions',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: ProxiColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$subscribedCount subscribed • $totalCount available',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: ProxiColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.option,
    required this.busy,
    required this.onToggle,
  });

  final SessionOption option;
  final bool busy;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final typeColor = option.scheduleType == 'recurring'
        ? ProxiColors.accentViolet
        : ProxiColors.accentBlue;

    return Container(
      decoration: BoxDecoration(
        color: ProxiColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: option.subscribed
              ? ProxiColors.accentEmerald.withValues(alpha: 0.5)
              : ProxiColors.borderDefault,
          width: option.subscribed ? 1.5 : 1,
        ),
        boxShadow: option.subscribed
            ? [
                BoxShadow(
                  color: ProxiColors.accentEmerald.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (option.subscribed) ...[
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: ProxiColors.accentEmeraldSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      size: 16,
                      color: ProxiColors.accentEmerald,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    option.sessionName,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: ProxiColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: option.scheduleType == 'recurring'
                        ? ProxiColors.accentVioletSoft
                        : ProxiColors.accentBlueSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    option.scheduleType == 'recurring'
                        ? 'Recurring'
                        : 'One-time',
                    style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: typeColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _MetaRow(
              icon: Icons.location_on_outlined,
              text: option.locationName,
            ),
            _MetaRow(
              icon: Icons.schedule_outlined,
              text: option.scheduleText,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: option.subscribed
                  ? OutlinedButton.icon(
                      onPressed: busy ? null : onToggle,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ProxiColors.accentEmerald,
                        side: const BorderSide(
                          color: ProxiColors.accentEmerald,
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle, size: 18),
                      label: Text(
                        'Subscribed',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : FilledButton.icon(
                      onPressed: busy ? null : onToggle,
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text('Subscribe'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          Icon(icon, size: 16, color: ProxiColors.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: ProxiColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: ProxiColors.accentRed,
                  size: 38,
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    color: ProxiColors.accentRed,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: onRetry,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.event_busy_outlined,
              size: 42,
              color: ProxiColors.textMuted,
            ),
            const SizedBox(height: 10),
            Text(
              'No sessions are available yet.',
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: ProxiColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Ask an administrator to create a one-time or recurring check-in schedule.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: ProxiColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SessionOption {
  SessionOption({
    required this.scheduleId,
    required this.scheduleType,
    required this.sessionName,
    required this.locationName,
    required this.beaconId,
    required this.scheduleText,
    required this.subscribed,
  });

  final String scheduleId;
  final String scheduleType;
  final String sessionName;
  final String locationName;
  final String beaconId;
  final String scheduleText;
  bool subscribed;

  factory SessionOption.fromJson(
    Map<String, dynamic> json, {
    required String forcedType,
  }) {
    final type = (json['schedule_type'] ?? forcedType).toString();
    final id = (json['schedule_id'] ??
            json['recurring_id'] ??
            json['session_id'] ??
            json['id'] ??
            '')
        .toString();

    return SessionOption(
      scheduleId: id,
      scheduleType: type,
      sessionName:
          (json['session_name'] ?? json['name'] ?? 'Unnamed Session')
              .toString(),
      locationName:
          (json['location_name'] ?? json['location'] ?? 'Unknown Location')
              .toString(),
      beaconId: (json['beacon_id'] ?? 'Unknown').toString(),
      scheduleText: _scheduleText(json, type),
      subscribed: json['subscribed'] == true,
    );
  }

  static String _scheduleText(Map<String, dynamic> json, String type) {
    if (type == 'recurring') {
      final repeatType = (json['repeat_type'] ?? 'weekly').toString();
      final repeatDays = _formatRepeatDays(json['repeat_days']);
      final startTime = (json['start_time'] ?? '—').toString();
      final endTime = (json['end_time'] ?? '—').toString();
      final startDate = (json['start_date'] ?? '').toString();
      final endDate = (json['end_date'] ?? '').toString();

      final startFormatted = _formatDateString(startDate);
      final endFormatted = _formatDateString(endDate);

      final dateText = endFormatted.isEmpty
          ? 'From $startFormatted • No end date'
          : '$startFormatted – $endFormatted';

      return '${_capitalize(repeatType)} • $repeatDays • ${_formatTimeString(startTime)} – ${_formatTimeString(endTime)} • $dateText';
    }

    final start = (json['start_time'] ?? '').toString();
    final end = (json['end_time'] ?? '').toString();

    return '${_formatFullDateTime(start)} – ${_formatFullDateTime(end)}';
  }

  /// Handles server timestamps safely.
  ///
  /// If the backend sends a timestamp with timezone info, for example:
  /// 2026-05-14T08:19:00Z
  /// or:
  /// 2026-05-14T08:19:00+00:00
  /// it converts it to the phone's local time.
  ///
  /// If the backend sends a timestamp without timezone info, for example:
  /// 2026-05-14T03:19:00
  /// it keeps it as-is.
  static DateTime? _parseDateTimeForDisplay(String value) {
    if (value.isEmpty || value == 'null') return null;

    final cleaned = value.trim();

    final hasTimezone =
        cleaned.endsWith('Z') ||
        RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(cleaned);

    final parsed = DateTime.tryParse(cleaned);
    if (parsed == null) return null;

    if (hasTimezone || parsed.isUtc) {
      return parsed.toLocal();
    }

    return parsed;
  }

  static String _formatDateString(String value) {
    final parsed = _parseDateTimeForDisplay(value);
    if (parsed == null) return value.isEmpty || value == 'null' ? '' : value;

    return formatReadableDateShort(parsed);
  }

  static String _formatTimeString(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return value;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return value;

    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0
        ? 12
        : hour > 12
            ? hour - 12
            : hour;

    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  static String _formatFullDateTime(String value) {
    final parsed = _parseDateTimeForDisplay(value);
    if (parsed == null) return value.isEmpty ? '—' : value;

    final date = formatReadableDateShort(parsed);

    final period = parsed.hour >= 12 ? 'PM' : 'AM';
    final displayHour = parsed.hour == 0
        ? 12
        : parsed.hour > 12
            ? parsed.hour - 12
            : parsed.hour;

    final time =
        '$displayHour:${parsed.minute.toString().padLeft(2, '0')} $period';

    return '$date $time';
  }

  static String _formatRepeatDays(dynamic value) {
    final map = {
      'mon': 'Mon',
      'tue': 'Tue',
      'wed': 'Wed',
      'thu': 'Thu',
      'fri': 'Fri',
      'sat': 'Sat',
      'sun': 'Sun',
    };

    final raw = value is List
        ? value.map((e) => e.toString()).toList()
        : value
            .toString()
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();

    if (raw.isEmpty) return '—';

    final lower = raw.map((e) => e.toLowerCase()).toList();

    if (lower.length == 5 &&
        ['mon', 'tue', 'wed', 'thu', 'fri'].every(lower.contains)) {
      return 'Weekdays';
    }

    if (lower.length == 7 &&
        ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']
            .every(lower.contains)) {
      return 'Daily';
    }

    return lower.map((day) => map[day] ?? day).join(', ');
  }

  static String _capitalize(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return trimmed;

    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }
}