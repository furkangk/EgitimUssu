import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ekran okuyucu denetimi: semantik ağaçta **düğme** olarak duyurulan ve devre
/// dışı olmayan her düğüm dokunma (tap) eylemi taşımalı.
///
/// `Semantics(excludeSemantics: true)` alt ağaçtaki `InkWell`/`GestureDetector`
/// eylemini de siler; `onTap` ayrıca verilmezse TalkBack/VoiceOver "düğme" der
/// ama çift dokunuş hiçbir şey yapmaz (bkz. `doc/architecture/accessibility.md`).
/// Çağırmadan önce `tester.ensureSemantics()` açık olmalı.
List<String> untappableButtons(WidgetTester tester) {
  final offenders = <String>[];
  void visit(SemanticsNode node) {
    final data = node.getSemanticsData();
    final flags = data.flagsCollection;
    if (flags.isButton &&
        !flags.isHidden &&
        flags.isEnabled != Tristate.isFalse &&
        !data.hasAction(SemanticsAction.tap)) {
      offenders.add('"${data.label}"');
    }
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  for (final view in tester.binding.renderViews) {
    final root = view.owner?.semanticsOwner?.rootSemanticsNode;
    if (root != null) visit(root);
  }
  return offenders;
}
