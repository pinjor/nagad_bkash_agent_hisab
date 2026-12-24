import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_error.dart';
import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_icon.dart';
import 'profile_parts.dart';

/// `.profile-card` (web Settings.tsx): name (owner edits), phone (owner edits), PIN
/// with the eye and রিসেট. Errors go to [onError], shown under the page as the web does.
class ProfileCard extends ConsumerStatefulWidget {
  const ProfileCard({
    super.key,
    required this.isAdmin,
    required this.name,
    required this.phone,
    required this.pin,
    required this.onPhone,
    required this.onError,
    required this.onReset,
  });

  final bool isAdmin;
  final String name, phone, pin;
  final ValueChanged<String> onPhone, onError;
  final VoidCallback onReset;

  @override
  ConsumerState<ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends ConsumerState<ProfileCard> {
  bool _naming = false, _phoneEdit = false, _showPin = false;
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _nameTap() async {
    if (!_naming) {
      _name.text = widget.name;
      setState(() => _naming = true);
      return;
    }
    final next = _name.text.trim();
    if (next.isEmpty) return;
    try {
      final saved = await ref.read(hisabApiProvider).setOwnName(next);
      final store = ref.read(localStoreProvider);
      final session = await store.session();
      if (session != null) await store.saveSession(session.copyWith(name: saved));
      await store.updateSettings(SettingsCompanion(ownerName: Value(saved)));
      if (mounted) setState(() => _naming = false);
      widget.onError('');
    } catch (cause) {
      widget.onError(cause is ApiError && cause.code == 'name_taken' ? 'এই নাম আছে' : 'নাম সেভ হয়নি');
    }
  }

  Future<void> _phoneTap() async {
    if (!_phoneEdit) {
      _phone.text = widget.phone;
      setState(() => _phoneEdit = true);
      return;
    }
    final draft = _phone.text;
    if (!RegExp(r'^01\d{9}$').hasMatch(draft)) {
      widget.onError('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে');
      return;
    }
    try {
      final saved = await ref.read(hisabApiProvider).setOwnPhone(draft);
      widget.onPhone(saved);
      if (mounted) setState(() => _phoneEdit = false);
      widget.onError('');
    } catch (cause) {
      widget.onError(cause is ApiError && cause.code == 'phone_taken' ? 'এই ফোন আছে' : 'ফোন সেভ হয়নি');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: profilePaper,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0x1A203A2E), blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileHead(
            editing: _naming,
            name: widget.name,
            field: _name,
            onEdit: widget.isAdmin ? _nameTap : null,
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Expanded(
                    child: ProfileTile(
                      colour: const Color(0xFFD5F0DF),
                      icon: 'phone',
                      label: 'ফোন',
                      action: widget.isAdmin
                          ? MiniIconButton(icon: _phoneEdit ? 'check' : 'pencil', tip: _phoneEdit ? 'ফোন সেভ' : 'ফোন বদলান', onTap: _phoneTap)
                          : null,
                      children: [
                        if (widget.isAdmin && _phoneEdit)
                          InlineField(fieldKey: const Key('profile-phone'), controller: _phone, phone: true)
                        else
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(widget.phone.isEmpty ? 'ফোন নেই' : widget.phone, style: profileValue),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ProfileTile(
                      colour: const Color(0xFFF9EAE4),
                      icon: 'lock',
                      label: 'পিন',
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(_showPin && widget.pin.isNotEmpty ? widget.pin : '••••', style: profileValue),
                              ),
                            ),
                            IconButton(
                              tooltip: _showPin ? 'পিন লুকান' : 'পিন দেখুন',
                              onPressed: () => setState(() => _showPin = !_showPin),
                              icon: HisabIcon(_showPin ? 'eye-off' : 'eye', size: 18, color: profileInk),
                            ),
                          ],
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              backgroundColor: profileInk,
                              shape: const StadiumBorder(),
                              textStyle: profileFont.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
                            ),
                            onPressed: widget.onReset,
                            child: const Text('রিসেট'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
