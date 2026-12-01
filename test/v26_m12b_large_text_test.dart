// v2.6 M12B (M12A-D11): at large system text sizes on a small phone the
// Mastery progress count and the challenge number stay visible. The text
// scale itself is never reduced.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:quantumquiz/models/campaign_progress.dart';
import 'package:quantumquiz/screens/home_page.dart';
import 'package:quantumquiz/widgets/level_type_headers.dart';
import 'support/mastery_math_test_platform.dart';

const _smallPhone = Size(360, 640);

Widget _scaled(double scale, Widget child) => Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child,
      ),
    );

void main() {
  useMasteryMathTestPlatform();
  setUpAll(() => PackageInfo.setMockInitialValues(
        appName: 'Qubit Quest',
        packageName: 'com.example.qubitquest',
        version: '2.6.0',
        buildNumber: '37',
        buildSignature: '',
      ));

  for (final scale in [1.0, 1.3, 1.6]) {
    testWidgets('home Mastery count is on the first line at ${scale}x',
        (tester) async {
      tester.view.physicalSize = _smallPhone;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = CampaignProgressController(
          store: InMemoryCampaignProgressStore(CampaignProgressState.fresh()));
      await controller.load();
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => _scaled(scale, child!),
        home: HomePage(progressController: controller),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final subtitle = find.textContaining('completed • ');
      expect(subtitle, findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(subtitle);
      final text = paragraph.text.toPlainText();
      final count = text.substring(0, text.indexOf(' • '));
      expect(count, matches(RegExp(r'^\d+ / \d+ completed$')));
      // The count comes first and the subtitle may use two lines, so an
      // ellipsis can only shorten the description. (Widget tests render the
      // square-glyph test font; real-font fitting is verified on device.)
      final subtitleText = tester.widget<Text>(subtitle);
      expect(subtitleText.maxLines, 2);
      // Tiles grow with the text size instead of clipping it.
      final tile = tester.getSize(
          find.byKey(const ValueKey('home-action-Mastery Challenges')));
      expect(tile.height, greaterThanOrEqualTo(88 * scale - 0.5));
    });

    testWidgets('challenge header keeps its number at ${scale}x',
        (tester) async {
      tester.view.physicalSize = _smallPhone;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => _scaled(scale, child!),
        home: Scaffold(
          appBar: MasteryActivityHeader(
            title: 'Mastery Challenge 12',
            subtitle: 'Uncompute the Hidden Turn',
            isCompleted: false,
            actions: [
              IconButton(onPressed: () {}, icon: const Icon(Icons.school)),
              IconButton(onPressed: () {}, icon: const Icon(Icons.settings)),
            ],
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final title = find.byKey(const ValueKey('canonical-mastery-title'));
      final shown = tester.widget<Text>(title).data!;
      expect(shown, endsWith('12'));
      final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: title, matching: find.byType(RichText)));
      expect(paragraph.didExceedMaxLines, isFalse,
          reason: '"$shown" is truncated at ${scale}x');
      // The full title is kept (wrapping if needed) or, when shortened,
      // still announced in full.
      final widget = tester.widget<Text>(title);
      expect(widget.semanticsLabel ?? widget.data, 'Mastery Challenge 12');
    });
  }

  test('only the Mastery prefix is shortened', () {
    expect(ActivityIdentityTitle.shortened('Mastery Challenge 3'),
        'Challenge 3');
    expect(ActivityIdentityTitle.shortened('Lesson 3'), 'Lesson 3');
  });
}
