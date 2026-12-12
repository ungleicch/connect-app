import 'package:connect/app/connect_app.dart';
import 'package:connect/features/chat/data/in_memory_chat_repository.dart';
import 'package:connect/features/chat/domain/models.dart';
import 'package:connect/features/chat/domain/translator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 5, 15);

  Future<InMemoryChatRepository> open(
    WidgetTester tester, {
    ChatSession? session,
    List<ChatMessage>? messages,
    Translator? translator,
    String button = 'Open chat',
    bool demoTimeControls = false,
  }) async {
    final repository = InMemoryChatRepository(
      clock: () => now,
      autoReply: false,
      demoTimeControls: demoTimeControls,
      session: session,
      messages: messages,
    );
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      ConnectApp(
        repository: repository,
        translator: translator ?? _EchoTranslator(),
        clock: demoTimeControls ? repository.now : () => now,
      ),
    );
    await tester.tap(find.text(button));
    await tester.pump();
    return repository;
  }

  testWidgets('sending a message shows it in the thread', (tester) async {
    await open(tester);
    expect(find.byIcon(Icons.attach_file), findsNothing);
    expect(find.byIcon(Icons.image_outlined), findsNothing);

    await tester.enterText(find.byKey(const Key('chat-input')), 'Hello there');
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();

    expect(find.text('Hello there'), findsOneWidget);
    expect(find.text('こんにちは。会えてうれしいです。'), findsOneWidget);
  });

  testWidgets('an empty send stays in the composer and explains why', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();
    expect(find.text('Enter a message.'), findsOneWidget);
    expect(find.byKey(const Key('chat-input')), findsOneWidget);
  });

  testWidgets('emoji pictographs are removed before the message is shown', (tester) async {
    await open(tester);
    await tester.enterText(find.byKey(const Key('chat-input')), 'hello 😀');
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();
    await tester.pump();

    expect(find.text('hello'), findsOneWidget);
    expect(find.textContaining('😀'), findsNothing);
    expect(
      find.text('Emoji were removed. ASCII emoticons are ok.'),
      findsOneWidget,
    );
  });

  testWidgets('the emoticon picker inserts an ASCII emoticon', (tester) async {
    final repository = await open(tester);
    await tester.tap(find.byKey(const Key('emoticon-toggle')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('emoticon-0')));
    await tester.pump();

    final field = tester.widget<TextField>(find.byKey(const Key('chat-input')));
    expect(field.controller?.text, ':)');

    await tester.tap(find.byKey(const Key('emoticon-toggle')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();
    expect(repository.messages.last.originalText, ':)');
    expect(find.text(':)'), findsOneWidget);
  });

  testWidgets('shows a warning when under an hour remains', (tester) async {
    final session = ChatSession.demo(now: now).copyWith(
      expiresAt: now.add(const Duration(minutes: 30)),
    );
    await open(tester, session: session, messages: const []);
    expect(find.text('Less than an hour left in this chat.'), findsOneWidget);
    expect(find.text('Japan · 00:30:00'), findsOneWidget);
    expect(find.byKey(const Key('chat-input')), findsOneWidget);
  });

  testWidgets('an ended session disables input', (tester) async {
    final session = ChatSession.demo(now: now).copyWith(expiresAt: now);
    await open(
      tester,
      session: session,
      messages: const [],
      button: 'Read chat',
    );
    expect(find.byKey(const Key('chat-ended')), findsOneWidget);
    expect(find.text('Chat ended'), findsOneWidget);
    expect(find.text('Japan · Ended'), findsOneWidget);
    expect(find.byKey(const Key('chat-input')), findsNothing);
  });

  testWidgets('local UC4 requires mutual consent and expires', (tester) async {
    await open(tester, demoTimeControls: true);
    expect(find.text('Enter my social handle'), findsNothing);

    await tester.tap(find.text('Demo: End chat now'));
    await tester.pumpAndSettle();
    expect(find.text('Chat ended'), findsOneWidget);
    expect(find.byKey(const Key('chat-input')), findsNothing);
    expect(find.textContaining('@yuki_demo'), findsNothing);

    await tester.tap(find.text('Enter my social handle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '@an_demo');
    await tester.pump();
    await tester.tap(find.text('Agree to share'));
    await tester.pumpAndSettle();
    expect(find.text('You agreed. Waiting for Yuki to agree.'), findsOneWidget);
    expect(find.textContaining('@yuki_demo'), findsNothing);
    expect(find.textContaining('@an_demo'), findsNothing);

    await tester.tap(find.text('Simulate Yuki agreeing'));
    await tester.pumpAndSettle();
    expect(find.text('Yuki shared: @yuki_demo'), findsOneWidget);
    expect(find.text('You shared: @an_demo'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read chat'));
    await tester.pumpAndSettle();
    expect(find.text('Yuki shared: @yuki_demo'), findsOneWidget);

    await tester.tap(find.text('Demo: End sharing now'));
    await tester.pumpAndSettle();
    expect(find.text('Social sharing window ended.'), findsOneWidget);
    expect(find.textContaining('@yuki_demo'), findsNothing);
    expect(find.textContaining('@an_demo'), findsNothing);
    expect(find.text('Enter my social handle'), findsNothing);
  });

  testWidgets('translate toggles a received message back to the original', (tester) async {
    final repository = await open(
      tester,
      messages: [
        ChatMessage(
          messageId: 'partner-1',
          sessionId: 'demo-session',
          senderId: 'demo-user-jp',
          originalText: 'こんにちは',
          sentAt: now,
        ),
      ],
      translator: _ScriptedTranslator({'こんにちは': 'Hello'}),
    );

    await tester.tap(find.text('Translate'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('こんにちは'), findsNothing);
    expect(repository.messages.single.translatedText, 'Hello');

    await tester.tap(find.text('Show original'));
    await tester.pump();

    expect(find.text('こんにちは'), findsOneWidget);
    expect(find.text('Hello'), findsNothing);
  });
}

class _EchoTranslator extends Translator {
  @override
  Future<String?> translate({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    return text;
  }
}

class _ScriptedTranslator extends Translator {
  _ScriptedTranslator(this.results);

  final Map<String, String?> results;

  @override
  Future<String?> translate({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    return results[text];
  }
}
