import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget/view/screen/settings_screen.dart';

void main() {
  testWidgets('Settings opens the bundled guide and follows a section link',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    final Finder entry = find.text('My Budgeter guide');
    await tester.drag(find.byType(ListView), const Offset(0, -550));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(entry.hitTestable());
      await tester.pump();
      await rootBundle.loadString('docs/functional-guide.md');
    });
    await tester.pumpAndSettle();

    final Finder markdown = find.byType(MarkdownBody);
    expect(markdown, findsWidgets);
    final Finder bills = find.text('Recurring bills', findRichText: true).last;
    expect(bills.hitTestable(), findsNothing);
    final MarkdownBody contents = tester.widget<MarkdownBody>(markdown.first);
    contents.onTapLink!('Recurring bills', '#recurring-bills', '');
    await tester.pumpAndSettle();
    expect(bills.hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
  });
}
