import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'checkin_historypage.dart';
import 'login_page.dart';
import 'proxicheck_theme.dart';
import 'subscription_page.dart';

const String kBaseUrl = "http://104.131.190.7/api";
final Api api = Api(baseUrl: kBaseUrl);

const String kCheckinChannelId = 'checkin_channel';
const String kCheckinChannelName = 'Check-ins';
const String kCheckedInKeysPref = 'checked_in_keys';

final FlutterLocalNotificationsPlugin _notifs =
    FlutterLocalNotificationsPlugin();

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

PendingCheckIn? _pendingCheckIn;

// ── Human-readable date formatter ────────────────

String formatReadableDate(DateTime dt) {
  const days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday', 'Sunday',
  ];
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  final d = dt.day;
  String suffix;
  if (d >= 11 && d <= 13) {
    suffix = 'th';
  } else {
    switch (d % 10) {
      case 1:
        suffix = 'st';
        break;
      case 2:
        suffix = 'nd';
        break;
      case 3:
        suffix = 'rd';
        break;
      default:
        suffix = 'th';
    }
  }

  return '${days[dt.weekday - 1]}, ${months[dt.month - 1]} $d$suffix ${dt.year}';
}

String formatReadableDateShort(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  final d = dt.day;
  String suffix;
  if (d >= 11 && d <= 13) {
    suffix = 'th';
  } else {
    switch (d % 10) {
      case 1:
        suffix = 'st';
        break;
      case 2:
        suffix = 'nd';
        break;
      case 3:
        suffix = 'rd';
        break;
      default:
        suffix = 'th';
    }
  }

  return '${months[dt.month - 1]} $d$suffix ${dt.year}';
}

// ── Models & helpers ─────────────────────────────

class PendingCheckIn {
  final int beaconId;
  final int? roomId;
  final int? rssi;
  final String sessionId;
  final String sessionName;
  final String locationName;

  PendingCheckIn({
    required this.beaconId,
    required this.sessionId,
    required this.sessionName,
    required this.locationName,
    this.roomId,
    this.rssi,
  });
}

String _sessionDeviceKey({required String sessionId}) {
  return 'device:$sessionId';
}

int _notificationIdForSession(String sessionId) {
  return sessionId.hashCode & 0x7fffffff;
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {}

void _openConfirmInApp(PendingCheckIn data) {
  final nav = navigatorKey.currentState;

  if (nav == null) {
    _pendingCheckIn = data;
    return;
  }

  nav.push(
    MaterialPageRoute(
      builder: (_) => ConfirmCheckInPage(
        beaconId: data.beaconId,
        roomId: data.roomId,
        rssi: data.rssi,
        sessionId: data.sessionId,
        sessionName: data.sessionName,
        locationName: data.locationName,
      ),
    ),
  );
}

Future<void> _initNotifications() async {
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidInit);

  await _notifs.initialize(
    initSettings,
    onDidReceiveNotificationResponse: (NotificationResponse r) async {
      final payload = r.payload;
      if (payload == null) return;

      final data = jsonDecode(payload) as Map<String, dynamic>;

      final beaconId = (data['beaconId'] as num?)?.toInt() ?? -1;
      final roomId = (data['roomId'] as num?)?.toInt();
      final rssi = (data['rssi'] as num?)?.toInt();

      final sessionId = data['sessionId']?.toString() ?? '';
      final sessionName =
          data['sessionName']?.toString() ?? 'Current Check-in Session';
      final locationName =
          data['locationName']?.toString() ?? 'Current Location';

      final actionId = r.actionId;

      if (actionId == 'confirm' || actionId == null || actionId.isEmpty) {
        _openConfirmInApp(
          PendingCheckIn(
            beaconId: beaconId,
            roomId: roomId,
            rssi: rssi,
            sessionId: sessionId,
            sessionName: sessionName,
            locationName: locationName,
          ),
        );
      }
    },
    onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
  );

  const channel = AndroidNotificationChannel(
    kCheckinChannelId,
    kCheckinChannelName,
    description: 'Prompts to confirm ProxiCheck presence check-ins',
    importance: Importance.high,
  );

  await _notifs
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  await _notifs
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();

  await Permission.notification.request();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initNotifications();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ProxiCheck',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: proxiCheckTheme(),
      home: const AuthGate(),
    );
  }
}

// ═════════════════════════════════════════════════
// AuthGate
// ═════════════════════════════════════════════════

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _checking = true;
  bool _loggedIn = false;
  bool _hasSubscriptions = false;
  bool _triedAutoLogin = false;
  Map<String, dynamic>? _me;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<bool> _checkHasSubscriptions() async {
    try {
      return await api.hasActiveSubscriptions();
    } catch (_) {
      return false;
    }
  }

  Future<void> _boot() async {
    try {
      final me = await api.me();
      final hasSubscriptions = await _checkHasSubscriptions();

      if (!mounted) return;

      setState(() {
        _me = me;
        _checking = false;
        _loggedIn = true;
        _hasSubscriptions = hasSubscriptions;
      });
      return;
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      _me = null;
      _checking = false;
      _loggedIn = false;
      _hasSubscriptions = false;
    });

    if (!_triedAutoLogin) {
      _triedAutoLogin = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _openLogin());
    }
  }

  Future<void> _openLogin() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LoginPage(api: api)),
    );

    if (!mounted) return;

    if (ok == true) {
      try {
        final me = await api.me();
        final hasSubscriptions = await _checkHasSubscriptions();

        if (!mounted) return;

        setState(() {
          _me = me;
          _loggedIn = true;
          _hasSubscriptions = hasSubscriptions;
        });
      } catch (_) {
        if (!mounted) return;

        setState(() {
          _me = null;
          _loggedIn = false;
          _hasSubscriptions = false;
        });
      }
      return;
    }

    setState(() {
      _me = null;
      _loggedIn = false;
      _hasSubscriptions = false;
    });
  }

  Future<void> _handleLogout() async {
    await api.logout();

    if (!mounted) return;

    setState(() {
      _me = null;
      _loggedIn = false;
      _hasSubscriptions = false;
    });
  }

  Future<void> _afterSubscriptionContinue() async {
    final hasSubscriptions = await _checkHasSubscriptions();

    if (!mounted) return;

    setState(() {
      _hasSubscriptions = hasSubscriptions;
    });
  }

  Future<void> _openSubscriptionManager() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SubscriptionPage(
          api: api,
          onContinue: () async => Navigator.of(context).pop(),
          mustSubscribeBeforeContinue: false,
        ),
      ),
    );

    await _afterSubscriptionContinue();
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_loggedIn || _me == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ProxiColors.accentBlue.withValues(alpha: 0.2),
                      ProxiColors.accentViolet.withValues(alpha: 0.15),
                    ],
                  ),
                ),
                child: const Icon(
                  Icons.sensors,
                  size: 36,
                  color: ProxiColors.accentBlue,
                ),
              ),
              const SizedBox(height: 16),
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [
                    ProxiColors.accentBlue,
                    ProxiColors.accentViolet,
                  ],
                ).createShader(bounds),
                child: Text(
                  'ProxiCheck',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'BLE PROXIMITY CHECK-IN',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 10,
                  color: ProxiColors.textMuted,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 32),
              ProxiGradientButton(
                onPressed: _openLogin,
                label: 'Sign In',
                icon: Icons.login,
              ),
            ],
          ),
        ),
      );
    }

    if (!_hasSubscriptions) {
      return SubscriptionPage(
        api: api,
        mustSubscribeBeforeContinue: true,
        onLogout: _handleLogout,
        onContinue: _afterSubscriptionContinue,
      );
    }

    return ProxiCheckHomePage(
      onLogout: _handleLogout,
      onManageSessions: _openSubscriptionManager,
      fullName: (_me!['full_name'] ?? '').toString(),
      username: (_me!['username'] ?? '').toString(),
      role: (_me!['role'] ?? '').toString(),
    );
  }
}

// ═════════════════════════════════════════════════
// Confirm Check-in Page
// ═════════════════════════════════════════════════

class ConfirmCheckInPage extends StatefulWidget {
  final int beaconId;
  final int? roomId;
  final int? rssi;
  final String sessionId;
  final String sessionName;
  final String locationName;

  const ConfirmCheckInPage({
    super.key,
    required this.beaconId,
    required this.sessionId,
    required this.sessionName,
    required this.locationName,
    this.roomId,
    this.rssi,
  });

  @override
  State<ConfirmCheckInPage> createState() => _ConfirmCheckInPageState();
}

class _ConfirmCheckInPageState extends State<ConfirmCheckInPage> {
  bool saving = false;

  Future<void> _saveCheckIn() async {
    setState(() => saving = true);

    try {
      final result = await api.sendCheckIn(beaconId: widget.beaconId);

      final prefs = await SharedPreferences.getInstance();
      final key = _sessionDeviceKey(sessionId: widget.sessionId);
      final checkedInKeys =
          prefs.getStringList(kCheckedInKeysPref) ?? <String>[];

      if (!checkedInKeys.contains(key)) {
        checkedInKeys.add(key);
        await prefs.setStringList(kCheckedInKeysPref, checkedInKeys);
      }

      final status = (result['status'] ?? 'Present').toString();
      final sessionName =
          result['session_name']?.toString() ?? widget.sessionName;
      final locationName =
          result['location_name']?.toString() ?? widget.locationName;

      String title;
      final body = '$sessionName • $locationName';

      switch (status) {
        case 'Late':
          title = 'Checked in late ⚠️';
          break;
        case 'Review':
          title = 'Check-in under review 🔍';
          break;
        case 'Rejected':
          title = 'Check-in rejected ❌';
          break;
        default:
          title = 'Checked in ✅';
      }

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          kCheckinChannelId,
          kCheckinChannelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

      await _notifs.show(
        _notificationIdForSession(widget.sessionId),
        title,
        body,
        details,
      );

      if (!mounted) return;

      final msg = status == 'Late'
          ? 'Checked in as LATE for $sessionName'
          : status == 'Review'
              ? 'Check-in flagged for review'
              : status == 'Rejected'
                  ? 'Check-in was rejected'
                  : 'Checked in for $sessionName';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ $msg')),
      );

      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Check-in failed: $e')),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rssiText = widget.rssi == null ? '—' : '${widget.rssi} dBm';

    final rssiColor = widget.rssi == null
        ? ProxiColors.textMuted
        : widget.rssi! >= -60
            ? ProxiColors.accentEmerald
            : widget.rssi! >= -75
                ? ProxiColors.accentAmber
                : ProxiColors.accentRed;

    final rssiLabel = widget.rssi == null
        ? 'No signal'
        : widget.rssi! >= -60
            ? 'Strong signal'
            : widget.rssi! >= -75
                ? 'Moderate signal'
                : 'Weak signal';

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Check-in')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ProxiAccentCard(
          accentColor: ProxiColors.accentBlue,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      ProxiColors.accentBlue.withValues(alpha: 0.15),
                      ProxiColors.accentViolet.withValues(alpha: 0.1),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  size: 40,
                  color: ProxiColors.accentBlue,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Check in now?',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: ProxiColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              _InfoRow(label: 'Session', value: widget.sessionName),
              _InfoRow(label: 'Location', value: widget.locationName),
              _InfoRow(
                label: 'Signal',
                value: '$rssiLabel ($rssiText)',
                valueColor: rssiColor,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed:
                          saving ? null : () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ProxiGradientButton(
                      onPressed: saving ? null : _saveCheckIn,
                      label: saving ? 'Saving...' : 'Confirm',
                      isLoading: saving,
                      icon: Icons.check_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.jetBrainsMono(
              fontSize: 11,
              color: ProxiColors.textMuted,
              letterSpacing: 0.5,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: valueColor ?? ProxiColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════
// ActiveScheduleWindow model
// ═════════════════════════════════════════════════

class ActiveScheduleWindow {
  final String sessionName;
  final String locationName;
  final String beaconId;
  final String scheduleType;
  final String timeLabel;

  const ActiveScheduleWindow({
    required this.sessionName,
    required this.locationName,
    required this.beaconId,
    required this.scheduleType,
    required this.timeLabel,
  });
}

// ═════════════════════════════════════════════════
// ProxiCheckHomePage — stateful with all scan logic
// ═════════════════════════════════════════════════

class ProxiCheckHomePage extends StatefulWidget {
  const ProxiCheckHomePage({
    super.key,
    required this.onLogout,
    required this.onManageSessions,
    required this.fullName,
    required this.username,
    required this.role,
  });

  final Future<void> Function() onLogout;
  final Future<void> Function() onManageSessions;
  final String fullName;
  final String username;
  final String role;

  @override
  State<ProxiCheckHomePage> createState() => _ProxiCheckHomePageState();
}

class _ProxiCheckHomePageState extends State<ProxiCheckHomePage> {
  bool isScanning = false;
  bool _checkingScheduleWindow = true;
  bool _hasActiveSubscribedSession = false;
  String _scheduleMessage = 'Checking subscribed sessions...';
  ActiveScheduleWindow? _activeSchedule;


  final Map<String, DateTime> _lastPromptAt = {};

  StreamSubscription<List<ScanResult>>? _scanSub;
  Timer? _scheduleTimer;
  SharedPreferences? _prefs;

  static const Duration _promptCooldown = Duration(seconds: 30);
  static const int _checkInRssiThreshold = -70;

  @override
  void initState() {
    super.initState();
    _initPrefs();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_pendingCheckIn != null) {
        final d = _pendingCheckIn!;
        _pendingCheckIn = null;
        _openConfirmInApp(d);
      }

      await _checkActiveSubscriptionWindow();

      _scheduleTimer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => _checkActiveSubscriptionWindow(),
      );
    });
  }

  Future<void> _initPrefs() async {
    _prefs = await SharedPreferences.getInstance();
  }

  @override
  void dispose() {
    _scheduleTimer?.cancel();
    _scanSub?.cancel();

    try {
      FlutterBluePlus.stopScan();
    } catch (_) {}

    super.dispose();
  }

  // ── Schedule window check ──────────────────────

  Future<void> _checkActiveSubscriptionWindow() async {
    if (mounted) {
      setState(() {
        _checkingScheduleWindow = true;
        _scheduleMessage = 'Checking subscribed sessions...';
      });
    }

    try {
      final data = await api.getAvailableSessions();
      final now = DateTime.now();

      final active = _findActiveSubscribedSchedule(data, now);
      final canScan = active != null;

      if (!mounted) return;

      setState(() {
        _activeSchedule = active;
        _hasActiveSubscribedSession = canScan;
        _checkingScheduleWindow = false;
        _scheduleMessage = canScan
            ? 'Active subscribed session found. Scanning for your beacon.'
            : 'No subscribed session is active right now.';
      });

      if (canScan && !isScanning) {
        await _startScan();
      }

      if (!canScan && isScanning) {
        await _stopScan();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _activeSchedule = null;
        _hasActiveSubscribedSession = false;
        _checkingScheduleWindow = false;
        _scheduleMessage = 'Could not check your subscribed sessions.';
      });

      if (isScanning) {
        await _stopScan();
      }
    }
  }

  ActiveScheduleWindow? _findActiveSubscribedSchedule(
    Map<String, dynamic> data,
    DateTime now,
  ) {
    final oneTime = data['one_time'] as List<dynamic>? ?? <dynamic>[];
    final recurring = data['recurring'] as List<dynamic>? ?? <dynamic>[];

    for (final raw in oneTime) {
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      if (item['subscribed'] != true) continue;

      final startRaw = item['start_time']?.toString();
      final endRaw = item['end_time']?.toString();
      if (startRaw == null || endRaw == null) continue;

      final start = DateTime.tryParse(startRaw);
      final end = DateTime.tryParse(endRaw);
      if (start == null || end == null) continue;

      final inWindow =
          (now.isAtSameMomentAs(start) || now.isAfter(start)) &&
              (now.isAtSameMomentAs(end) || now.isBefore(end));

      if (!inWindow) continue;

      return ActiveScheduleWindow(
        sessionName: item['session_name']?.toString() ?? 'Check-in Session',
        locationName:
            item['location_name']?.toString() ?? 'Assigned Location',
        beaconId: item['beacon_id']?.toString() ?? '—',
        scheduleType: 'One-time',
        timeLabel: _formatOneTimeWindow(start, end),
      );
    }

    for (final raw in recurring) {
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      if (item['subscribed'] != true) continue;

      final status = item['status']?.toString().toLowerCase();
      if (status != 'active') continue;

      final startDateRaw = item['start_date']?.toString();
      final startTimeRaw = item['start_time']?.toString();
      final endTimeRaw = item['end_time']?.toString();
      if (startDateRaw == null ||
          startTimeRaw == null ||
          endTimeRaw == null) {
        continue;
      }

      final today = DateTime(now.year, now.month, now.day);
      final startDateParsed = DateTime.tryParse(startDateRaw);
      if (startDateParsed == null) continue;

      final startDate = DateTime(
        startDateParsed.year,
        startDateParsed.month,
        startDateParsed.day,
      );

      if (today.isBefore(startDate)) continue;

      final endDateRaw = item['end_date']?.toString();
      if (endDateRaw != null && endDateRaw.isNotEmpty) {
        final endDateParsed = DateTime.tryParse(endDateRaw);
        if (endDateParsed != null) {
          final endDate = DateTime(
            endDateParsed.year,
            endDateParsed.month,
            endDateParsed.day,
          );

          if (today.isAfter(endDate)) continue;
        }
      }

      final repeatType =
          item['repeat_type']?.toString().toLowerCase() ?? '';
      final repeatDaysRaw = item['repeat_days']?.toString() ?? '';
      final dayCode = _weekdayCode(now.weekday);
      final repeatDays = repeatDaysRaw
          .split(',')
          .map((e) => e.trim().toLowerCase())
          .where((e) => e.isNotEmpty)
          .toSet();

      bool dayMatches = false;
      if (repeatType == 'daily') {
        dayMatches = true;
      } else if (repeatType == 'weekdays') {
        dayMatches = {'mon', 'tue', 'wed', 'thu', 'fri'}.contains(dayCode);
      } else {
        dayMatches = repeatDays.contains(dayCode);
      }

      if (!dayMatches) continue;

      final startMinutes = _timeToMinutes(startTimeRaw);
      final endMinutes = _timeToMinutes(endTimeRaw);
      final nowMinutes = now.hour * 60 + now.minute;

      if (startMinutes == null || endMinutes == null) continue;

      final inWindow =
          nowMinutes >= startMinutes && nowMinutes <= endMinutes;
      if (!inWindow) continue;

      return ActiveScheduleWindow(
        sessionName:
            item['session_name']?.toString() ?? 'Check-in Schedule',
        locationName:
            item['location_name']?.toString() ?? 'Assigned Location',
        beaconId: item['beacon_id']?.toString() ?? '—',
        scheduleType: 'Recurring',
        timeLabel:
            '${_formatTimeOnly(startTimeRaw)} – ${_formatTimeOnly(endTimeRaw)}',
      );
    }

    return null;
  }

  String _weekdayCode(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'mon';
      case DateTime.tuesday:
        return 'tue';
      case DateTime.wednesday:
        return 'wed';
      case DateTime.thursday:
        return 'thu';
      case DateTime.friday:
        return 'fri';
      case DateTime.saturday:
        return 'sat';
      case DateTime.sunday:
        return 'sun';
      default:
        return '';
    }
  }

  int? _timeToMinutes(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return null;

    return hour * 60 + minute;
  }

  String _formatTimeOnly(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return value;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return value;

    final d = DateTime(2026, 1, 1, hour, minute);
    return TimeOfDay.fromDateTime(d).format(context);
  }

  String _formatOneTimeWindow(DateTime start, DateTime end) {
    final startDate = formatReadableDateShort(start);
    final startTime = TimeOfDay.fromDateTime(start).format(context);
    final endTime = TimeOfDay.fromDateTime(end).format(context);
    return '$startDate • $startTime – $endTime';
  }

  // ── Permissions ────────────────────────────────

  Future<void> _ensurePermissions() async {
    final scan = await Permission.bluetoothScan.request();
    final connect = await Permission.bluetoothConnect.request();

    if (!scan.isGranted || !connect.isGranted) {
      throw Exception('Bluetooth permission not granted');
    }
  }

  // ── Check-in dedup ─────────────────────────────

  bool _isCheckedInForSession(String sessionId) {
    final prefs = _prefs;
    if (prefs == null) return false;

    final key = _sessionDeviceKey(sessionId: sessionId);

    return (prefs.getStringList(kCheckedInKeysPref) ?? <String>[])
        .contains(key);
  }

  // ── Prompt logic ───────────────────────────────

  Future<void> _maybePromptCheckIn(
    ProxiData parsed,
    int rssi,
    DateTime now,
  ) async {
    if (!_hasActiveSubscribedSession) return;
    if (rssi < _checkInRssiThreshold) return;

    final when = now;
    final beaconResolveCooldownKey = 'resolve:${parsed.beaconId}';
    final lastResolve = _lastPromptAt[beaconResolveCooldownKey];

    if (lastResolve != null &&
        when.difference(lastResolve) < const Duration(seconds: 10)) {
      return;
    }

    _lastPromptAt[beaconResolveCooldownKey] = when;

    late Map<String, dynamic> session;

    try {
      session = await api.resolveCheckInSession(beaconId: parsed.beaconId);
    } catch (_) {
      return;
    }

    final sessionId = session['session_id']?.toString() ?? '';
    if (sessionId.isEmpty) return;

    if (_isCheckedInForSession(sessionId)) return;

    final sessionPromptCooldownKey =
        _sessionDeviceKey(sessionId: sessionId);
    final lastPrompt = _lastPromptAt[sessionPromptCooldownKey];

    if (lastPrompt != null &&
        when.difference(lastPrompt) < _promptCooldown) {
      return;
    }

    _lastPromptAt[sessionPromptCooldownKey] = when;

    final sessionName =
        session['session_name']?.toString() ?? 'Current Check-in Session';
    final locationName =
        session['location_name']?.toString() ?? 'Current Location';

    await _showCheckInPrompt(
      beaconId: parsed.beaconId,
      roomId: parsed.roomId,
      rssi: rssi,
      sessionId: sessionId,
      sessionName: sessionName,
      locationName: locationName,
    );
  }

  Future<void> _showCheckInPrompt({
    required int beaconId,
    required int? roomId,
    required int rssi,
    required String sessionId,
    required String sessionName,
    required String locationName,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        kCheckinChannelId,
        kCheckinChannelName,
        importance: Importance.high,
        priority: Priority.high,
        actions: [
          AndroidNotificationAction(
            'confirm',
            'Check in',
            showsUserInterface: true,
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            'cancel',
            'Cancel',
            showsUserInterface: false,
            cancelNotification: true,
          ),
        ],
      ),
    );

    await _notifs.show(
      _notificationIdForSession(sessionId),
      'ProxiCheck: Check-in Available',
      '$sessionName • $locationName',
      details,
      payload: jsonEncode({
        'roomId': roomId,
        'beaconId': beaconId,
        'rssi': rssi,
        'sessionId': sessionId,
        'sessionName': sessionName,
        'locationName': locationName,
      }),
    );
  }

  // ── Scan control ───────────────────────────────

  Future<void> _startScan() async {
    if (isScanning) return;

    if (!_hasActiveSubscribedSession) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_scheduleMessage)),
      );
      return;
    }

    setState(() => isScanning = true);

    try {
      await _ensurePermissions();

      final state = await FlutterBluePlus.adapterState.first;
      if (state != BluetoothAdapterState.on) {
        throw Exception('Please turn on Bluetooth first.');
      }

      await _scanSub?.cancel();

      _scanSub = FlutterBluePlus.onScanResults.listen((results) {
        for (final r in results) {
          final parsed = _parseProxiCheck(r.advertisementData);
          if (parsed == null) continue;

          unawaited(_maybePromptCheckIn(parsed, r.rssi, r.timeStamp));
        }
      });

      await FlutterBluePlus.startScan(
        continuousUpdates: true,
        removeIfGone: const Duration(seconds: 6),
        androidScanMode: AndroidScanMode.lowLatency,
      );

    } catch (e) {
        await _scanSub?.cancel();

      try {
        await FlutterBluePlus.stopScan();
      } catch (_) {}

      if (mounted) {
        setState(() => isScanning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scan failed: $e')),
        );
      }
    }
  }

  Future<void> _stopScan() async {
    await _scanSub?.cancel();

    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}

    if (mounted) setState(() => isScanning = false);
  }

  // ── BLE parser ─────────────────────────────────

  ProxiData? _parseProxiCheck(AdvertisementData ad) {
    for (final entry in ad.manufacturerData.entries) {
      final bytes = entry.value;

      for (int i = 0; i + 3 < bytes.length; i++) {
        if (bytes[i] == 'P'.codeUnitAt(0) &&
            bytes[i + 1] == 'C'.codeUnitAt(0)) {
          return ProxiData(
            beaconId: bytes[i + 2],
            roomId: bytes[i + 3],
          );
        }
      }
    }

    return null;
  }

  // ── Derived getters ────────────────────────────

  Color get _statusColor {
    if (_checkingScheduleWindow) return ProxiColors.accentAmber;
    if (_hasActiveSubscribedSession && isScanning) {
      return ProxiColors.accentEmerald;
    }
    if (_hasActiveSubscribedSession) return ProxiColors.accentBlue;
    return ProxiColors.accentAmber;
  }

  // ── Build ──────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final schedule = _activeSchedule;

    return Scaffold(
      appBar: AppBar(
        title: ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [ProxiColors.accentBlue, ProxiColors.accentViolet],
          ).createShader(bounds),
          child: Text(
            'ProxiCheck',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'My sessions',
            icon: const Icon(Icons.event_available_outlined, size: 20),
            onPressed: () async {
              await _stopScan();
              await widget.onManageSessions();
              await _checkActiveSubscriptionWindow();
            },
          ),
          IconButton(
            tooltip: 'My check-ins',
            icon: const Icon(Icons.history, size: 20),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CheckInHistoryPage(api: api),
                ),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 20),
            onSelected: (v) async {
              if (v == 'refresh') {
                await _checkActiveSubscriptionWindow();
              } else if (v == 'logout') {
                await _stopScan();
                await widget.onLogout();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'refresh',
                child: Text('Refresh session'),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'logout',
                child: Text(
                  'Sign out',
                  style: GoogleFonts.plusJakartaSans(
                    color: ProxiColors.accentRed,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _checkActiveSubscriptionWindow,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              // ── Profile ──────────────────────
              _UserCard(
                fullName: widget.fullName,
                username: widget.username,
                role: widget.role,
              ),

              const SizedBox(height: 20),

              // ── Status section ───────────────
              const ProxiSectionHeader(label: 'Status'),
              _StatusCard(
                title: _checkingScheduleWindow
                    ? 'Checking schedule...'
                    : _hasActiveSubscribedSession
                        ? 'Check-in window active'
                        : 'No active check-in window',
                message: _scheduleMessage,
                color: _statusColor,
                icon: _hasActiveSubscribedSession
                    ? Icons.event_available_outlined
                    : Icons.event_busy_outlined,
              ),

              const SizedBox(height: 20),

              // ── Session section ──────────────
              const ProxiSectionHeader(label: 'Session'),
              if (schedule != null)
                _ActiveSessionCard(schedule: schedule)
              else
                _NoActiveSessionCard(
                  onManageSessions: widget.onManageSessions,
                ),

              const SizedBox(height: 20),

              // ── Auto-scan notice (no technical scanner details) ──
              _AutoScanNoticeCard(
                isScanning: isScanning,
                hasActiveWindow: _hasActiveSubscribedSession,
                message: _scheduleMessage,
              ),

              const SizedBox(height: 24),

              // ── Actions ──────────────────────
              const ProxiSectionHeader(label: 'Quick Actions'),
              ProxiGradientButton(
                onPressed: () async {
                  await _stopScan();
                  await widget.onManageSessions();
                  await _checkActiveSubscriptionWindow();
                },
                label: 'Manage My Sessions',
                icon: Icons.tune,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CheckInHistoryPage(api: api),
                    ),
                  );
                },
                icon: const Icon(Icons.history, size: 18),
                label: const Text('View My Check-ins'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════
// Home page UI widgets
// ═════════════════════════════════════════════════

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.fullName,
    required this.username,
    required this.role,
  });

  final String fullName;
  final String username;
  final String role;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ProxiColors.accentBlue.withValues(alpha: 0.08),
            ProxiColors.accentViolet.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ProxiColors.borderDefault),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  ProxiColors.accentBlue,
                  ProxiColors.accentViolet,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              fullName.isNotEmpty ? fullName[0].toUpperCase() : '?',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ProxiColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Text(
                      '@$username',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11,
                        color: ProxiColors.textMuted,
                        letterSpacing: 0.3,
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 3,
                      height: 3,
                      decoration: const BoxDecoration(
                        color: ProxiColors.textMuted,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: ProxiColors.accentBlueSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        role.toUpperCase(),
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: ProxiColors.accentBlue,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.title,
    required this.message,
    required this.color,
    required this.icon,
  });

  final String title;
  final String message;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ProxiAccentCard(
      accentColor: color,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: ProxiColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: ProxiColors.textSecondary,
                    height: 1.4,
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

class _ActiveSessionCard extends StatelessWidget {
  const _ActiveSessionCard({required this.schedule});

  final ActiveScheduleWindow schedule;

  @override
  Widget build(BuildContext context) {
    return ProxiAccentCard(
      accentColor: ProxiColors.accentEmerald,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PulsingDot(color: ProxiColors.accentEmerald, size: 10),
              const SizedBox(width: 10),
              Text(
                'ACTIVE SESSION',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: ProxiColors.accentEmerald,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            schedule.sessionName,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: ProxiColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _SessionDetail(
            label: 'Location',
            value: schedule.locationName,
          ),
          _SessionDetail(label: 'Type', value: schedule.scheduleType),
          _SessionDetail(label: 'Window', value: schedule.timeLabel),
        ],
      ),
    );
  }
}

class _NoActiveSessionCard extends StatelessWidget {
  const _NoActiveSessionCard({required this.onManageSessions});

  final Future<void> Function() onManageSessions;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ProxiColors.textMuted.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.schedule_outlined,
                size: 32,
                color: ProxiColors.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Waiting for your session',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: ProxiColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Scanning begins automatically when a subscribed session is active.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: ProxiColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AutoScanNoticeCard extends StatelessWidget {
  const _AutoScanNoticeCard({
    required this.isScanning,
    required this.hasActiveWindow,
    required this.message,
  });

  final bool isScanning;
  final bool hasActiveWindow;
  final String message;

  @override
  Widget build(BuildContext context) {
    final color = isScanning
        ? ProxiColors.accentEmerald
        : hasActiveWindow
            ? ProxiColors.accentBlue
            : ProxiColors.accentAmber;

    final title = isScanning
        ? 'Auto-scan active'
        : hasActiveWindow
            ? 'Scanning will start soon'
            : 'Auto-scan paused';

    final subtitle = isScanning
        ? 'Quietly searching for your ProxiCheck beacon. No action needed.'
        : hasActiveWindow
            ? 'Session is active — scanning starts when Bluetooth is ready.'
            : 'Scanning resumes when a subscribed session window opens.';

    return ProxiAccentCard(
      accentColor: color,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isScanning ? Icons.sensors : Icons.schedule_outlined,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: ProxiColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: ProxiColors.textSecondary,
                    height: 1.5,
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

class _SessionDetail extends StatelessWidget {
  const _SessionDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 11,
                color: ProxiColors.textMuted,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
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

// ═════════════════════════════════════════════════
// ProxiData model
// ═════════════════════════════════════════════════

class ProxiData {
  final int beaconId;
  final int roomId;

  ProxiData({
    required this.beaconId,
    required this.roomId,
  });
}