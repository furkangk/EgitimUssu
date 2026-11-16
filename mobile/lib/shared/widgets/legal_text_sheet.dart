import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const consentDocumentVersion = 'v0-taslak';
Future<void> showLegalText(BuildContext context, {bool sharing = false}) async {
  final l = AppLocalizations.of(context);
  try {
    final raw = await rootBundle.loadString(
      sharing
          ? 'assets/legal/kvkk_acik_riza_metni.md'
          : 'assets/legal/kvkk_aydinlatma_metni.md',
    );
    if (!context.mounted) return;
    // Preserve every draft paragraph; omit only knowledge-base metadata.
    final text = raw.replaceFirst(RegExp(r'^---\s*\n[\s\S]*?\n---\s*\n'), '');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(c).height * .85,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      sharing ? l.p21consent_sharing : l.p21consent_notice,
                      style: Theme.of(c).textTheme.titleLarge,
                    ),
                    Text(l.p21consent_draft),
                    Text(l.p21consent_turkish),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: SelectableText(
                    text,
                    style: Theme.of(c).textTheme.bodyMedium,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(l.p21consent_close),
              ),
            ],
          ),
        ),
      ),
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.p21consent_loadFailed)));
    }
  }
}
