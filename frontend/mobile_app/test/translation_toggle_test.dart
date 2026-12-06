import 'package:connect/features/chat/data/app_translator.dart';
import 'package:connect/features/chat/data/chat_repository.dart';
import 'package:connect/features/chat/data/in_memory_chat_repository.dart';
import 'package:connect/features/chat/domain/models.dart';
import 'package:connect/features/chat/domain/translator.dart';
import 'package:connect/features/chat/presentation/chat_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const original = 'こんにちは';
  final now = DateTime.utc(2026, 12, 5, 12);

  InMemoryChatRepository repository() {
    return InMemoryChatRepository(
      clock: () => now,
      autoReply: false,
      messages: [
        ChatMessage(
          messageId: 'partner-1',
          sessionId: 'demo-session',
          senderId: 'demo-user-jp',
          originalText: original,
          sentAt: now,
        ),
      ],
    );
  }

  test('toggles to the reader language and reuses the stored translation', () async {
    final repo = repository();
    final translator = _ScriptedTranslator({original: 'Hello'});
    final controller = ChatController(
      repository: repo,
      translator: translator,
      clock: () => now,
    );
    controller.start();
    addTearDown(controller.dispose);
    addTearDown(repo.dispose);

    final partner = controller.messages.single;
    expect(controller.textFor(partner), original);

    await controller.toggleTranslation(partner.messageId);
    expect(controller.textFor(controller.messages.single), 'Hello');
    expect(controller.isShowingTranslation(partner.messageId), isTrue);
    expect(repo.messages.single.translatedText, 'Hello');
    expect(translator.calls, 1);
    expect(translator.lastTarget, 'en');
    expect(translator.lastSource, 'ja');

    await controller.toggleTranslation(partner.messageId);
    expect(controller.textFor(controller.messages.single), original);
    expect(controller.isShowingTranslation(partner.messageId), isFalse);

    await controller.toggleTranslation(partner.messageId);
    expect(controller.textFor(controller.messages.single), 'Hello');
    expect(translator.calls, 1);
  });

  test('stays on the original text when translation fails', () async {
    final repo = repository();
    final translator = _ScriptedTranslator({original: null});
    final controller = ChatController(
      repository: repo,
      translator: translator,
      clock: () => now,
    );
    controller.start();
    addTearDown(controller.dispose);
    addTearDown(repo.dispose);

    await controller.toggleTranslation('partner-1');
    expect(controller.textFor(controller.messages.single), original);
    expect(repo.messages.single.translatedText, isNull);
    expect(controller.isShowingTranslation('partner-1'), isFalse);
    expect(controller.takeBanner(), 'Translation is unavailable right now.');
  });

  test('does not translate the reader\'s own messages', () async {
    final repo = repository();
    final translator = _ScriptedTranslator({original: 'Hello'});
    final controller = ChatController(
      repository: repo,
      translator: translator,
      clock: () => now,
    );
    controller.start();
    addTearDown(controller.dispose);
    addTearDown(repo.dispose);

    final sent = await controller.send('See you :)');
    expect(sent, isA<SendAccepted>());
    final mine = controller.messages.last;
    expect(mine.isMine(repo.session.myUserId), isTrue);

    await controller.toggleTranslation(mine.messageId);
    expect(translator.calls, 0);
    expect(controller.textFor(mine), 'See you :)');
  });

  test('fallback translator uses the second service when the first returns nothing', () async {
    final primary = _ScriptedTranslator({'hi': null});
    final fallback = _ScriptedTranslator({'hi': 'hola'});
    final translator = FallbackTranslator(primary: primary, fallback: fallback);
    final result = await translator.translate(text: 'hi', targetLanguage: 'es');
    expect(result, 'hola');
    expect(primary.calls, 1);
    expect(fallback.calls, 1);
  });
}

class _ScriptedTranslator extends Translator {
  _ScriptedTranslator(this.results);

  final Map<String, String?> results;
  int calls = 0;
  String? lastTarget;
  String? lastSource;

  @override
  Future<String?> translate({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    calls += 1;
    lastTarget = targetLanguage;
    lastSource = sourceLanguage;
    return results[text];
  }
}
