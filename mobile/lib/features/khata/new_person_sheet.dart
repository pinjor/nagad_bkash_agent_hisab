import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../../core/widgets/send_card.dart';
import '../../core/widgets/taka_field.dart';
import '../../core/theme/hisab_palette.dart';

/// The person a [NewPersonSheet] queued.
typedef NewPerson = ({String id, String name});

/// নতুন মানুষ (People.tsx `addPerson` dialog). Pops with the queued person.
class NewPersonSheet extends ConsumerStatefulWidget {
  const NewPersonSheet({super.key});

  @override
  ConsumerState<NewPersonSheet> createState() => _NewPersonSheetState();
}

class _NewPersonSheetState extends ConsumerState<NewPersonSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final who = _name.text.trim();
    if (who.isEmpty || _busy) return; // an empty name does nothing (web)
    if (_phone.text.trim().isNotEmpty && !phoneOk(_phone.text)) {
      setState(() => _error = 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে');
      return;
    }
    _busy = true;
    try {
      final id = await ref.read(localStoreProvider).queuePerson(who, phoneDigits(_phone.text));
      if (mounted) Navigator.of(context).pop<NewPerson>((id: id, name: who));
    } catch (_) {
      if (mounted) setState(() => _error = 'সেভ হয়নি');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const SheetHeader(title: 'নতুন মানুষ'),
        Text(
          'যার সঙ্গে ধার রাখবেন, তার নাম দিন। ফোন না থাকলে খালি রাখুন।',
          style: TextStyle(fontSize: 15, color: context.hx.mutedForeground),
        ),
        const FieldLabel('নাম'),
        TextField(
          key: const Key('person-name'),
          controller: _name,
          inputFormatters: [LengthLimitingTextInputFormatter(60)],
          decoration: const InputDecoration(hintText: 'যেমন করিম'),
        ),
        Text(
          'ফোন, না থাকলে খালি রাখুন',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.hx.mutedForeground),
        ),
        TextField(
          key: const Key('person-phone'),
          controller: _phone,
          keyboardType: TextInputType.phone,
          inputFormatters: const [phoneDigitsFormatter],
          decoration: const InputDecoration(hintText: 'যেমন ০১৭১১০০০০০০'),
        ),
        FormError(_error),
        FilledButton(onPressed: _add, child: const Text('খাতায় যোগ করুন')),
      ],
    );
  }
}
