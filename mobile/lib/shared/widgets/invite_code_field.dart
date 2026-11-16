import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class InviteCodeField extends StatelessWidget {
  const InviteCodeField({
    super.key,
    required this.controller,
    this.enabled = true,
  });
  final TextEditingController controller;
  final bool enabled;
  @override
  Widget build(BuildContext context) => TextFormField(
    key: const Key('invite-code'),
    controller: controller,
    enabled: enabled,
    textCapitalization: TextCapitalization.characters,
    autocorrect: false,
    inputFormatters: [
      FilteringTextInputFormatter.allow(RegExp('[a-zA-Z2-9]')),
      LengthLimitingTextInputFormatter(8),
    ],
    decoration: InputDecoration(
      labelText: AppLocalizations.of(context).p21_inviteCode,
    ),
    validator: (text) =>
        RegExp(
          r'^[A-HJ-KM-NP-Z2-9]{8}$',
        ).hasMatch((text ?? '').trim().toUpperCase())
        ? null
        : AppLocalizations.of(context).p21_codeInvalid,
  );
}
