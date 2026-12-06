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

  test(
    'toggles to the reader language and reuses the stored translation',
    () async {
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
    },
  );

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

  test('keeps a separate translation for each language', () async {
    final repo = repository();
    await repo.saveTranslation(
      messageId: 'partner-1',
      targetLanguage: 'en',
      translatedText: 'Hello',
    );
    await repo.saveTranslation(
      messageId: 'partner-1',
      targetLanguage: 'ES',
      translatedText: 'Hola',
    );
    addTearDown(repo.dispose);

    final message = repo.messages.single;
    expect(message.translationFor('en'), 'Hello');
    expect(message.translationFor('es'), 'Hola');
    expect(message.translationFor('fr'), isNull);
    expect(message.translations.keys, containsAll(['en', 'es']));
    // The single legacy column still holds the latest one.
    expect(message.translatedText, 'Hola');

    await repo.saveTranslation(
      messageId: 'partner-1',
      targetLanguage: 'en',
      translatedText: 'Hi there',
    );
    expect(repo.messages.single.translationFor('en'), 'Hi there');
    expect(repo.messages.single.translationFor('es'), 'Hola');
  });

  test('ignores a legacy translated_text that has no language', () async {
    final repo = InMemoryChatRepository(
      clock: () => now,
      autoReply: false,
      messages: [
        ChatMessage(
          messageId: 'partner-1',
          sessionId: 'demo-session',
          senderId: 'demo-user-jp',
          originalText: original,
          translatedText: 'Hola',
          sentAt: now,
        ),
      ],
    );
    final translator = _ScriptedTranslator({original: 'Hello'});
    final controller = ChatController(
      repository: repo,
      translator: translator,
      clock: () => now,
    );
    controller.start();
    addTearDown(controller.dispose);
    addTearDown(repo.dispose);

    await controller.toggleTranslation('partner-1');
    expect(translator.calls, 1);
    expect(controller.textFor(controller.messages.single), 'Hello');
  });

  test('parses embedded message_translations rows', () {
    final message = ChatMessage.fromRow({
      'message_id': 'm1',
      'session_id': 's1',
      'sender_id': 'u1',
      'original_text': 'hi',
      'translated_text': 'hola',
      'sent_at': '2026-12-05T12:00:00Z',
      'message_translations': [
        {'target_lang': 'es', 'translated_text': 'hola'},
        {'target_lang': 'FR', 'translated_text': 'salut'},
        {'target_lang': 'de', 'translated_text': '  '},
      ],
    });
    expect(message.translationFor('es'), 'hola');
    expect(message.translationFor('fr'), 'salut');
    expect(message.translationFor('de'), isNull);
    expect(
      ChatMessage.fromRow({
        'message_id': 'm2',
        'session_id': 's1',
        'sender_id': 'u1',
        'original_text': 'hi',
      }).translations,
      isEmpty,
    );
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
