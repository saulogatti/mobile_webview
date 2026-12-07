import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_inappwebview_example/widgets/webview/method_tester_widget.dart';

import '../../test_helpers/mock_inappwebview_platform.dart';

void main() {
  setUpAll(() {
    MockInAppWebViewPlatform.initialize();
  });

  group('MethodTesterWidget', () {
    testWidgets('renders search input and warning when controller is null', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MethodTesterWidget(controller: null)),
        ),
      );

      // The header is the search field; its hint shows the method count.
      expect(
        find.textContaining(RegExp(r'^Search \d+ methods')),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsOneWidget);
      expect(
        find.textContaining('WebView controller not available'),
        findsOneWidget,
      );
    });
  });
}
