import '../../core/l10n/text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/owner_run.dart';
import '../../core/providers.dart';
import '../../core/widgets/hisab_sheet.dart';
import '../employees/add_staff_sheet.dart' show StaffField;
import '../../core/theme/hisab_palette.dart';

/// তথ্য এডিট (ADR-0019), as the web's InfoEdit: নাম, ঠিকানা, মন্তব্য. The phone stays: the
/// photos belong to it. Pops the updated [InfoRecord].
class InfoEditSheet extends ConsumerStatefulWidget {
  const InfoEditSheet({super.key, required this.record});
  final InfoRecord record;

  @override
  ConsumerState<InfoEditSheet> createState() => _InfoEditSheetState();
}

class _InfoEditSheetState extends ConsumerState<InfoEditSheet> {
  late final _name = TextEditingController(text: widget.record.name);
  late final _address = TextEditingController(text: widget.record.address);
  late final _remarks = TextEditingController(text: widget.record.remarks);
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final name = _name.text.trim(), address = _address.text.trim(), remarks = _remarks.text.trim();
    if (name.isEmpty) return setState(() => _error = tr('core.016'));
    setState(() { _busy = true; _error = ''; });
    final why = await ownerRun(
      ref,
      () => ref.read(hisabApiProvider).editInfo(widget.record.txnId, name: name, address: address, remarks: remarks),
    );
    if (!mounted) return;
    setState(() { _busy = false; _error = why; });
    if (why.isEmpty) Navigator.of(context).pop(widget.record.copyWith(name: name, address: address, remarks: remarks));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      SheetHeader(title: tr('reports.004')),
      Text(tr('reports.005', {'phone': widget.record.phone}), style: context.hx.label),
      StaffField(label: tr('shell.078'), child: TextField(key: const Key('info-edit-name'), controller: _name, maxLength: 80, decoration: const InputDecoration(counterText: ''))),
      StaffField(label: tr('entry.029'), child: TextField(key: const Key('info-edit-address'), controller: _address, maxLength: 200, decoration: const InputDecoration(counterText: ''))),
      StaffField(label: tr('entry.031'), child: TextField(key: const Key('info-edit-remarks'), controller: _remarks, maxLength: 300, minLines: 2, maxLines: 4, decoration: const InputDecoration(counterText: ''))),
      FilledButton(
        key: const Key('info-edit-save'),
        onPressed: _busy ? null : _save,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: Text(tr('core.021')),
      ),
      FormError(_error),
    ],
  );
}
