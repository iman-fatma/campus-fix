import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../utils/validators.dart';
import 'widgets.dart';

enum NameStatus { idle, checking, available, taken, invalid, error }

class NameAvailabilityField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hintText;

  const NameAvailabilityField({
    super.key,
    required this.controller,
    this.label = 'Full Name',
    this.hintText = 'e.g. Ayesha Khan',
  });

  @override
  State<NameAvailabilityField> createState() => NameAvailabilityFieldState();
}

class NameAvailabilityFieldState extends State<NameAvailabilityField> {
  Timer? _debounce;
  NameStatus _status = NameStatus.idle;
  String _lastSeen = '';
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _lastSeen = NameRules.clean(widget.controller.text);
    widget.controller.addListener(_onTextChanged);

    // A pre-filled name (complete-profile screen) gets checked right away.
    if (_lastSeen.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scheduleCheck(immediate: true);
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _debounce?.cancel();
    super.dispose();
  }

  void _onTextChanged() {
    final current = NameRules.clean(widget.controller.text);
    if (current == _lastSeen) return;
    _lastSeen = current;
    _scheduleCheck();
  }

  void _scheduleCheck({bool immediate = false}) {
    _debounce?.cancel();
    final name = NameRules.clean(widget.controller.text);

    if (name.isEmpty) {
      _requestId++; // ignore any check still in flight
      _setStatus(NameStatus.idle);
      return;
    }
    if (NameRules.validate(name) != null) {
      _requestId++;
      _setStatus(NameStatus.invalid);
      return;
    }

    _setStatus(NameStatus.checking);
    _debounce = Timer(
      immediate ? Duration.zero : const Duration(milliseconds: 500),
          () => _runCheck(name),
    );
  }

  Future<NameStatus> _runCheck(String name) async {
    final id = ++_requestId;
    NameStatus result;
    try {
      final ok = await AuthService.isNameAvailable(name);
      result = ok ? NameStatus.available : NameStatus.taken;
    } catch (_) {
      result = NameStatus.error;
    }
    // Ignore the answer if the student kept typing in the meantime.
    if (!mounted || id != _requestId) return result;
    _setStatus(result);
    return result;
  }

  void _setStatus(NameStatus s) {
    if (!mounted || _status == s) return;
    setState(() => _status = s);
  }

  /// Called by the screen on submit: forces a fresh check and returns true
  /// only if the name is valid AND available.
  Future<bool> ensureAvailable() async {
    _debounce?.cancel();
    final name = NameRules.clean(widget.controller.text);
    if (NameRules.validate(name) != null) {
      _setStatus(NameStatus.invalid);
      return false;
    }
    _setStatus(NameStatus.checking);
    final result = await _runCheck(name);
    return result == NameStatus.available;
  }

  Widget? _suffix() {
    switch (_status) {
      case NameStatus.checking:
        return const Padding(
          padding: EdgeInsets.all(14),
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      case NameStatus.available:
        return Icon(Icons.check_circle_rounded, color: Colors.green.shade600);
      case NameStatus.taken:
        return Icon(Icons.cancel_rounded, color: Colors.red.shade600);
      default:
        return null;
    }
  }

  Widget _statusLine() {
    String? text;
    Color color = Colors.grey;

    switch (_status) {
      case NameStatus.checking:
        text = 'Checking availability...';
        color = Colors.grey.shade600;
        break;
      case NameStatus.available:
        text = 'This name is available';
        color = Colors.green.shade700;
        break;
      case NameStatus.taken:
        text = 'That name is already taken. Please choose another.';
        color = Colors.red.shade700;
        break;
      case NameStatus.error:
        text = "Couldn't check right now. Check your connection.";
        color = Colors.orange.shade800;
        break;
      default:
        break;
    }

    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomTextField(
          label: widget.label,
          controller: widget.controller,
          hintText: widget.hintText,
          prefixIcon: Icons.person_outline_rounded,
          suffixIcon: _suffix(),
          validator: (value) {
            final err = NameRules.validate(value);
            if (err != null) return err;
            if (_status == NameStatus.taken) {
              return 'That name is already taken';
            }
            return null;
          },
        ),
        _statusLine(),
      ],
    );
  }
}