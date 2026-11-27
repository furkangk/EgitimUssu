import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

class InviteCodeCard extends StatelessWidget {
  const InviteCodeCard({
    super.key,
    required this.code,
    required this.expiresOnUtc,
  });
  final String code;
  final DateTime expiresOnUtc;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SelectableText(code, style: Theme.of(context).textTheme.headlineSmall),
        Text(
          l.p21_expires(
            DateFormat.yMd(
              Localizations.localeOf(context).toString(),
            ).add_Hm().format(expiresOnUtc.toLocal()),
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              icon: const Icon(Icons.copy),
              label: Text(l.p21_copy),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: code));
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l.p21_copied)));
                }
              },
            ),
            Builder(
              builder: (buttonContext) => TextButton.icon(
                icon: const Icon(Icons.share),
                label: Text(l.p21_share),
                onPressed: () async {
                  final box = buttonContext.findRenderObject() as RenderBox;
                  try {
                    await SharePlus.instance.share(
                      ShareParams(
                        text: '${l.p21_inviteCode}: $code',
                        sharePositionOrigin:
                            box.localToGlobal(Offset.zero) & box.size,
                      ),
                    );
                  } on PlatformException {
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(l.p21_shareError)));
                    }
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
