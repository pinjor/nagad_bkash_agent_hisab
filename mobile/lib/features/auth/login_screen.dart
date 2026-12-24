import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_error.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme/hisab_colors.dart';
import '../../core/widgets/keypad.dart';
import 'session_actions.dart';

String _authError(Object cause) {
  if (cause is! ApiError) return 'সেভ হয়নি। আবার চেষ্টা করুন।';
  if (cause.status == 401 || cause.code == 'bad_login') return 'পিন মিলেনি';
  if (cause.code == 'bad_phone') return 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে';
  return 'সেভ হয়নি। আবার চেষ্টা করুন।';
}

/// Phone + PIN login, ported from the web's Login.tsx (needs internet).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.onLoggedIn});

  /// Called after the session is saved (the web navigates to `/`).
  final VoidCallback? onLoggedIn;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

enum _Pad { phone, pin }

class _LoginScreenState extends ConsumerState<LoginScreen> with SingleTickerProviderStateMixin {
  String _phone = '';
  String _pin = '';
  String _error = '';
  bool _wrong = false;
  bool _busy = false;
  _Pad _pad = _Pad.phone;
  String _sent = '';
  int _wrongGen = 0;
  Timer? _resetTimer;
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void dispose() {
    _resetTimer?.cancel();
    _shake.dispose();
    super.dispose();
  }

  void _fail(String message) {
    final gen = ++_wrongGen;
    setState(() {
      _error = message;
      _wrong = true;
    });
    _shake.forward(from: 0);
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted || _wrongGen != gen) return;
      setState(() {
        _pin = '';
        _wrong = false;
      });
      _check();
    });
  }

  /// The web's useEffect on [pin, phone, wrong, busy].
  void _check() {
    if (_pin.length < 4) {
      _sent = '';
      return;
    }
    if (_wrong || _busy) return;
    final need = _phone.trim().isEmpty
        ? 'আগে ফোন নম্বর লিখুন'
        : !phoneOk(_phone)
            ? 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'
            : '';
    if (need.isNotEmpty) {
      _fail(need);
      return;
    }
    final key = '${phoneDigits(_phone)}:$_pin';
    if (_sent == key) return;
    _sent = key;
    unawaited(_submit());
  }

  Future<void> _submit() async {
    if (_pin.length != 4 || _busy || _wrong) return;
    if (!phoneOk(_phone)) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      if (!ref.read(hisabControllerProvider).online) {
        setState(() => _error = 'ঢুকতে ইন্টারনেট লাগবে');
        return;
      }
      final result = await ref.read(hisabApiProvider).login(phoneDigits(_phone), _pin);
      await saveLogin(ref.read(localStoreProvider), result);
      widget.onLoggedIn?.call();
    } catch (cause) {
      if (mounted) _fail(_authError(cause));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _check();
      }
    }
  }

  void _changePin(String next) {
    if (_busy) return;
    _wrongGen += 1;
    setState(() {
      _wrong = false;
      _error = '';
      _pin = next.length > 4 ? next.substring(0, 4) : next;
    });
    _check();
  }

  void _onPad(String next) {
    if (_pad == _Pad.phone) {
      final typed = phoneDigits(next);
      setState(() {
        _phone = typed;
        if (typed.length == 11) _pad = _Pad.pin;
      });
      _check();
      return;
    }
    _changePin(next);
  }

  @override
  Widget build(BuildContext context) {
    final onPhone = _pad == _Pad.phone;
    final ready = _pin.length == 4 && phoneOk(_phone) && !_busy && !_wrong;
    BoxDecoration box(bool on, {bool wrong = false}) => BoxDecoration(
          color: HisabColors.card,
          borderRadius: BorderRadius.circular(HisabColors.radius),
          border: Border.all(
            color: wrong ? HisabColors.destructive : (on ? HisabColors.primary : HisabColors.border),
            width: on || wrong ? 2 : 1,
          ),
        );
    Widget need(String label) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: label, style: const TextStyle(fontWeight: FontWeight.w600)),
            const TextSpan(text: '*', style: TextStyle(color: HisabColors.destructive)),
          ])),
        );

    return Scaffold(
      backgroundColor: HisabColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: CircleAvatar(
                      radius: 30,
                      backgroundColor: HisabColors.accent,
                      child: Icon(Icons.shopping_bag_outlined, color: HisabColors.primary, size: 30),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('আমার হিসাব',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text('ফোন নম্বর লিখুন, তারপর পিন',
                      textAlign: TextAlign.center, style: TextStyle(color: HisabColors.mutedForeground)),
                  const SizedBox(height: 18),
                  need('ফোন'),
                  InkWell(
                    key: const Key('phone-box'),
                    onTap: () => setState(() => _pad = _Pad.phone),
                    child: Container(
                      height: 54,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: box(onPhone),
                      child: Row(children: [
                        const Icon(Icons.smartphone, color: HisabColors.mutedForeground),
                        const SizedBox(width: 10),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _phone.isEmpty ? 'যেমন ০১৭১১০০০০০০' : _phone,
                              style: TextStyle(
                                fontSize: 20,
                                color: _phone.isEmpty ? HisabColors.mutedForeground : HisabColors.foreground,
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 14),
                  need('পিন'),
                  AnimatedBuilder(
                    animation: _shake,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(math.sin(_shake.value * math.pi * 6) * 8 * (1 - _shake.value), 0),
                      child: child,
                    ),
                    child: InkWell(
                      key: const Key('pin-box'),
                      onTap: () => setState(() => _pad = _Pad.pin),
                      child: Container(
                        height: 54,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: box(!onPhone, wrong: _wrong),
                        child: Row(children: [
                          const Icon(Icons.lock_outline, color: HisabColors.mutedForeground),
                          const SizedBox(width: 10),
                          if (_pin.isEmpty)
                            const Text('৪ সংখ্যার পিন', style: TextStyle(fontSize: 18, color: HisabColors.mutedForeground))
                          else
                            Semantics(
                              label: _wrong ? 'পিন মিলেনি' : '${formatNumber(_pin.length, Digits.bn)}টি সংখ্যা',
                              child: Row(children: [
                                for (var i = 0; i < 4; i++)
                                  Container(
                                    width: 14,
                                    height: 14,
                                    margin: const EdgeInsets.only(right: 10),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: i < _pin.length
                                          ? (_wrong ? HisabColors.destructive : HisabColors.primary)
                                          : HisabColors.border,
                                    ),
                                  ),
                              ]),
                            ),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  KeyedSubtree(
                    key: Key(onPhone ? 'pad-phone' : 'pad-pin'),
                    child: Keypad(
                      key: const Key('login-keypad'),
                      value: onPhone ? phoneDigits(_phone) : _pin,
                      onChanged: _onPad,
                      pin: !onPhone,
                      quick: const [],
                      max: onPhone ? 11 : 4,
                    ),
                  ),
                  if (_error.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Semantics(
                      liveRegion: true,
                      child: Text(_error,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: HisabColors.destructive, fontWeight: FontWeight.w600)),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton(onPressed: ready ? _submit : null, child: const Text('ঢুকুন')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
