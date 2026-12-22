import 'package:flutter/material.dart';

import '../../../app/localization/app_localizations.dart';

class RenameMerchantDialog extends StatefulWidget {
  const RenameMerchantDialog({super.key, required this.initialName});

  final String initialName;

  @override
  State<RenameMerchantDialog> createState() => _RenameMerchantDialogState();
}

class _RenameMerchantDialogState extends State<RenameMerchantDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? get _trimmedName {
    final name = _controller.text.trim();
    return name.isEmpty ? null : name;
  }

  void _save() {
    final name = _trimmedName;
    if (name != null) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.renameMerchant),
      content: TextField(
        key: const Key('rename-merchant-field'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.merchantName),
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
