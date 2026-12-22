// Ekran okuyucu (VoiceOver / TalkBack) düğmeleri gerçekten açabilmeli:
// excludeSemantics alttaki dokunma eylemini de siler, onTap ayrıca verilmeli.
import 'package:emupaint/data/art_mode.dart';
import 'package:emupaint/widgets/mode_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('mod kartı ekran okuyucuyla açılır', (t) async {
    final h = t.ensureSemantics();
    var n = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 220,
            height: 200,
            child: ModeCard(
              kind: ModeKind.values.first,
              title: 'Kart',
              text: 'metin',
              onTap: () => n++,
            ),
          ),
        ),
      ),
    );
    t.semantics.tap(find.semantics.byLabel('Kart. metin'));
    expect(n, 1);
    h.dispose();
  });

  testWidgets('numara düğmesi ekran okuyucuyla seçilir', (t) async {
    final h = t.ensureSemantics();
    var n = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: NumberSwatch(
            number: 1,
            color: Colors.red,
            progress: 0,
            done: false,
            selected: false,
            onTap: () => n++,
          ),
        ),
      ),
    );
    t.semantics.tap(find.semantics.byLabel(RegExp('1')));
    expect(n, 1);
    h.dispose();
  });
}
