import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// X logo variants bundled with this package.
enum XLogoColor {
  /// Black X logo.
  black('assets/images/x_logo_black.svg'),

  /// White X logo.
  white('assets/images/x_logo_white.svg');

  /// Asset path of the SVG logo.
  final String path;

  const XLogoColor(this.path);
}

/// Ready-made connect/disconnect button for X (Twitter) OAuth 2.0.
///
/// Displays [label] when disconnected, or [username] when connected.
class XConnectButton extends StatelessWidget {
  /// Connected user label (e.g. `'@username'`, display name, or ID).
  /// Shows [label] when `null` or blank.
  final String? username;

  /// Shows a loading spinner and disables presses when `true`.
  final bool isLoading;

  /// Called when tapped in the disconnected state.
  final VoidCallback onConnect;

  /// Called when tapped in the connected state.
  final VoidCallback? onDisconnect;

  /// Label displayed when disconnected. Defaults to `'Sign in with X'`.
  final String label;

  /// Button background color. Defaults to X black (`#000000`).
  final Color backgroundColor;

  /// Text and spinner color. Auto-calculated from [backgroundColor] if omitted.
  final Color? foregroundColor;

  /// X logo variant. Defaults to [XLogoColor.white].
  final XLogoColor logoColor;

  /// Internal button padding.
  final EdgeInsetsGeometry padding;

  /// Button border shape.
  final OutlinedBorder? shape;

  /// Button height. Defaults to `42.0`.
  final double height;

  /// Optional fixed button width.
  final double? width;

  /// Creates a customizable [XConnectButton].
  const XConnectButton({
    super.key,
    required this.onConnect,
    this.onDisconnect,
    this.username,
    this.isLoading = false,
    this.label = 'Sign in with X',
    this.backgroundColor = const Color(0xFF000000),
    this.logoColor = XLogoColor.white,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    this.shape = const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
    ),
    this.height = 42.0,
    this.width,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final cleanUsername = username?.trim();
    final isConnected = cleanUsername != null && cleanUsername.isNotEmpty;

    final effectiveTextColor =
        foregroundColor ??
        (ThemeData.estimateBrightnessForColor(backgroundColor) ==
                Brightness.light
            ? Colors.black
            : Colors.white);

    return SizedBox(
      height: height,
      width: width,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: effectiveTextColor,
          padding: padding,
          shape: shape,
          elevation: 0,
        ),
        onPressed: isLoading ? null : (isConnected ? onDisconnect : onConnect),
        child: _buildContent(
          isConnected ? cleanUsername : null,
          effectiveTextColor,
        ),
      ),
    );
  }

  Widget _buildContent(String? connectedLabel, Color textColor) {
    if (isLoading) {
      return SizedBox(
        height: 22,
        width: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(textColor),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SvgPicture.asset(
          logoColor.path,
          package: 'x_connect',
          height: 20,
          width: 20,
        ),
        const SizedBox(width: 10),
        Text(
          connectedLabel ?? label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: textColor,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}
