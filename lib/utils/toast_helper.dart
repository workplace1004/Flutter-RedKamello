import 'package:flutter/material.dart';

class ToastHelper {
  static OverlayEntry? _overlayEntry;
  static bool _isVisible = false;

  static void showSuccess(String message) {
    _showToast(message, Colors.green);
  }

  static void showError(String message) {
    _showToast(message, Colors.red);
  }

  static void showInfo(String message) {
    _showToast(message, Colors.blue);
  }

  static void _showToast(String message, Color backgroundColor) {
    // Dismiss any existing toast
    _dismiss();

    // Use a post-frame callback to ensure the overlay is ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryShowToast(message, backgroundColor, 0);
    });
  }

  static void _tryShowToast(String message, Color backgroundColor, int retryCount) {
    final overlayState = _getOverlayState();
    if (overlayState == null) {
      // If overlay is not available and we haven't retried too many times, try again
      if (retryCount < 3) {
        Future.delayed(const Duration(milliseconds: 100), () {
          _tryShowToast(message, backgroundColor, retryCount + 1);
        });
      }
      return;
    }

    _insertToast(overlayState, message, backgroundColor);
  }

  static void _insertToast(OverlayState overlayState, String message, Color backgroundColor) {
    _overlayEntry = OverlayEntry(
      builder: (context) => _ToastWidget(
        message: message,
        backgroundColor: backgroundColor,
        onDismiss: _dismiss,
      ),
    );

    overlayState.insert(_overlayEntry!);
    _isVisible = true;

    // Auto dismiss after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      _dismiss();
    });
  }

  static void _dismiss() {
    if (_isVisible && _overlayEntry != null) {
      _overlayEntry!.remove();
      _overlayEntry = null;
      _isVisible = false;
    }
  }

  static OverlayState? _getOverlayState() {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return null;
    
    // Try to get overlay from the navigator's context
    final context = _navigatorKey.currentContext;
    if (context == null) return null;
    
    try {
      // First try with rootOverlay: false (current route's overlay)
      return Overlay.of(context, rootOverlay: false);
    } catch (e) {
      // If that fails, try with rootOverlay: true (root overlay)
      try {
        return Overlay.of(context, rootOverlay: true);
      } catch (e2) {
        // If both fail, return null
        return null;
      }
    }
  }

  static final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  static GlobalKey<NavigatorState> get navigatorKey => _navigatorKey;
}

class _ToastWidget extends StatefulWidget {
  final String message;
  final Color backgroundColor;
  final VoidCallback onDismiss;

  const _ToastWidget({
    required this.message,
    required this.backgroundColor,
    required this.onDismiss,
  });

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 50,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: widget.backgroundColor,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Expanded(
                    child: Text(
                      widget.message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
