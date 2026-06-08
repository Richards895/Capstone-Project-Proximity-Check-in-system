import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ProxiCheck shared color palette — refined for a modern, polished dark UI.
class ProxiColors {
  ProxiColors._();

  // ── Core backgrounds ──────────────────────────
  // Slightly warmer undertones for depth
  static const Color bgBase = Color(0xFF070B14);
  static const Color bgSurface = Color(0xFF0E1422);
  static const Color bgCard = Color(0xFF131A2C);
  static const Color bgCardHover = Color(0xFF182038);
  static const Color bgElevated = Color(0xFF1C2540);
  static const Color bgInput = Color(0xFF0B101C);

  // ── Text ────────────────────────────────────────
  static const Color textPrimary = Color(0xFFF0F2F8);
  static const Color textSecondary = Color(0xFF9AA3BC);
  static const Color textMuted = Color(0xFF515C74);

  // ── Accents ────────────────────────────────────
  static const Color accentBlue = Color(0xFF5B8DEF);
  static const Color accentEmerald = Color(0xFF2DD4A8);
  static const Color accentAmber = Color(0xFFF5B731);
  static const Color accentViolet = Color(0xFF9B7BF7);
  static const Color accentRed = Color(0xFFEF6B6B);

  // ── Soft accent fills ──────────────────────────
  static const Color accentBlueSoft = Color(0x145B8DEF);
  static const Color accentEmeraldSoft = Color(0x142DD4A8);
  static const Color accentAmberSoft = Color(0x14F5B731);
  static const Color accentVioletSoft = Color(0x149B7BF7);
  static const Color accentRedSoft = Color(0x14EF6B6B);

  // ── Borders ────────────────────────────────────
  static const Color borderDefault = Color(0x12FFFFFF);
  static const Color borderInput = Color(0x18FFFFFF);
  static const Color borderSubtle = Color(0x0AFFFFFF);

  // ── Glow / decorative ──────────────────────────
  static const Color glowBlue = Color(0x225B8DEF);
  static const Color glowViolet = Color(0x229B7BF7);
}

/// Builds the complete Material 3 ThemeData for the app.
ThemeData proxiCheckTheme() {
  final colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: ProxiColors.accentBlue,
    onPrimary: Colors.white,
    primaryContainer: ProxiColors.accentBlueSoft,
    onPrimaryContainer: ProxiColors.accentBlue,
    secondary: ProxiColors.accentViolet,
    onSecondary: Colors.white,
    secondaryContainer: ProxiColors.accentVioletSoft,
    onSecondaryContainer: ProxiColors.accentViolet,
    tertiary: ProxiColors.accentEmerald,
    onTertiary: Colors.white,
    tertiaryContainer: ProxiColors.accentEmeraldSoft,
    onTertiaryContainer: ProxiColors.accentEmerald,
    error: ProxiColors.accentRed,
    onError: Colors.white,
    errorContainer: ProxiColors.accentRedSoft,
    onErrorContainer: ProxiColors.accentRed,
    surface: ProxiColors.bgSurface,
    onSurface: ProxiColors.textPrimary,
    surfaceContainerHighest: ProxiColors.bgElevated,
    outline: ProxiColors.borderInput,
    outlineVariant: ProxiColors.borderDefault,
  );

  final textTheme =
      GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme).copyWith(
    displayLarge: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w800,
      color: ProxiColors.textPrimary,
    ),
    displayMedium: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w700,
      color: ProxiColors.textPrimary,
    ),
    displaySmall: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w700,
      color: ProxiColors.textPrimary,
    ),
    headlineLarge: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w700,
      color: ProxiColors.textPrimary,
    ),
    headlineMedium: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w700,
      color: ProxiColors.textPrimary,
    ),
    headlineSmall: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w600,
      color: ProxiColors.textPrimary,
    ),
    titleLarge: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w700,
      color: ProxiColors.textPrimary,
    ),
    titleMedium: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w600,
      color: ProxiColors.textPrimary,
    ),
    titleSmall: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w600,
      color: ProxiColors.textSecondary,
    ),
    bodyLarge: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w400,
      color: ProxiColors.textPrimary,
    ),
    bodyMedium: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w400,
      color: ProxiColors.textSecondary,
    ),
    bodySmall: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w400,
      color: ProxiColors.textMuted,
    ),
    labelLarge: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w600,
      color: ProxiColors.textPrimary,
    ),
    labelMedium: GoogleFonts.jetBrainsMono(
      fontWeight: FontWeight.w600,
      color: ProxiColors.textSecondary,
      fontSize: 11,
      letterSpacing: 0.5,
    ),
    labelSmall: GoogleFonts.jetBrainsMono(
      fontWeight: FontWeight.w400,
      color: ProxiColors.textMuted,
      fontSize: 10,
      letterSpacing: 0.4,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: ProxiColors.bgBase,
    textTheme: textTheme,

    // ── AppBar ──────────────────────────────────
    appBarTheme: AppBarTheme(
      backgroundColor: ProxiColors.bgBase,
      foregroundColor: ProxiColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: GoogleFonts.plusJakartaSans(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: ProxiColors.textPrimary,
      ),
      shape: const Border(
        bottom: BorderSide(color: ProxiColors.borderSubtle, width: 1),
      ),
    ),

    // ── Cards — glassmorphic feel ───────────────
    cardTheme: CardThemeData(
      color: ProxiColors.bgCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: ProxiColors.borderDefault, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),

    // ── Inputs ──────────────────────────────────
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ProxiColors.bgInput,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ProxiColors.borderInput),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ProxiColors.borderInput),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
            const BorderSide(color: ProxiColors.accentBlue, width: 1.5),
      ),
      labelStyle: GoogleFonts.plusJakartaSans(
        color: ProxiColors.textSecondary,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: GoogleFonts.plusJakartaSans(color: ProxiColors.textMuted),
      errorStyle: GoogleFonts.plusJakartaSans(
        color: ProxiColors.accentRed,
        fontSize: 12,
      ),
      prefixIconColor: ProxiColors.textMuted,
      suffixIconColor: ProxiColors.textMuted,
    ),

    // ── Filled buttons — gradient-ready ─────────
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ProxiColors.accentBlue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
        elevation: 0,
      ),
    ),

    // ── Text buttons ────────────────────────────
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ProxiColors.accentBlue,
        textStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),

    // ── Outlined buttons ────────────────────────
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ProxiColors.textPrimary,
        side: const BorderSide(color: ProxiColors.borderInput),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),

    // ── Chips ────────────────────────────────────
    chipTheme: ChipThemeData(
      backgroundColor: ProxiColors.accentBlueSoft,
      labelStyle: GoogleFonts.jetBrainsMono(
        fontWeight: FontWeight.w600,
        fontSize: 11,
        color: ProxiColors.accentBlue,
        letterSpacing: 0.3,
      ),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    ),

    // ── Segmented buttons ───────────────────────
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return ProxiColors.accentBlueSoft;
          }
          return Colors.transparent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return ProxiColors.accentBlue;
          }
          return ProxiColors.textMuted;
        }),
        side: const WidgetStatePropertyAll(
          BorderSide(color: ProxiColors.borderInput),
        ),
        textStyle: WidgetStatePropertyAll(
          GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    ),

    // ── FAB ─────────────────────────────────────
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: ProxiColors.accentBlue,
      foregroundColor: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),

    // ── SnackBar ────────────────────────────────
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ProxiColors.bgElevated,
      contentTextStyle: GoogleFonts.plusJakartaSans(
        color: ProxiColors.textPrimary,
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      behavior: SnackBarBehavior.floating,
      elevation: 8,
    ),

    // ── Dialogs ─────────────────────────────────
    dialogTheme: DialogThemeData(
      backgroundColor: ProxiColors.bgCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: GoogleFonts.plusJakartaSans(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: ProxiColors.textPrimary,
      ),
      contentTextStyle: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        color: ProxiColors.textSecondary,
      ),
    ),

    // ── Divider ─────────────────────────────────
    dividerTheme: const DividerThemeData(
      color: ProxiColors.borderDefault,
      thickness: 1,
    ),

    // ── ListTile ────────────────────────────────
    listTileTheme: ListTileThemeData(
      titleTextStyle: GoogleFonts.plusJakartaSans(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: ProxiColors.textPrimary,
      ),
      subtitleTextStyle: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        color: ProxiColors.textSecondary,
        height: 1.4,
      ),
      iconColor: ProxiColors.textMuted,
    ),

    // ── Icons ───────────────────────────────────
    iconTheme: const IconThemeData(color: ProxiColors.textSecondary),

    // ── PopupMenu ───────────────────────────────
    popupMenuTheme: PopupMenuThemeData(
      color: ProxiColors.bgElevated,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        color: ProxiColors.textPrimary,
      ),
    ),

    // ── BottomSheet ─────────────────────────────
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: ProxiColors.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────
// Reusable design widgets
// ─────────────────────────────────────────────────

/// A gradient-filled primary button for hero actions.
class ProxiGradientButton extends StatelessWidget {
  const ProxiGradientButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.isLoading = false,
    this.height = 52,
  });

  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final bool isLoading;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    return SizedBox(
      width: double.infinity,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: enabled
              ? const LinearGradient(
                  colors: [ProxiColors.accentBlue, ProxiColors.accentViolet],
                )
              : null,
          color: enabled ? null : ProxiColors.bgElevated,
          borderRadius: BorderRadius.circular(14),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: ProxiColors.accentBlue.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: MaterialButton(
          onPressed: enabled ? onPressed : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: Colors.white),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      label,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// A card with a subtle glowing left border accent.
class ProxiAccentCard extends StatelessWidget {
  const ProxiAccentCard({
    super.key,
    required this.child,
    this.accentColor = ProxiColors.accentBlue,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final Color accentColor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ProxiColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ProxiColors.borderDefault),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            Container(width: 3, color: accentColor),
            Expanded(child: Padding(padding: padding, child: child)),
          ],
        ),
      ),
    );
  }
}

/// Animated pulsing dot for live status indicators.
class PulsingDot extends StatefulWidget {
  const PulsingDot({
    super.key,
    required this.color,
    this.size = 10,
  });

  final Color color;
  final double size;

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        final opacity = 0.4 + 0.6 * _ctrl.value;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color.withValues(alpha: opacity),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.4 * _ctrl.value),
                blurRadius: 8,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Section header with optional trailing widget.
class ProxiSectionHeader extends StatelessWidget {
  const ProxiSectionHeader({
    super.key,
    required this.label,
    this.trailing,
  });

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4),
      child: Row(
        children: [
          Text(
            label.toUpperCase(),
            style: GoogleFonts.jetBrainsMono(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: ProxiColors.textMuted,
              letterSpacing: 1.5,
            ),
          ),
          if (trailing != null) ...[
            const Spacer(),
            trailing!,
          ],
        ],
      ),
    );
  }
}