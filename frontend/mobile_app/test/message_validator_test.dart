import 'package:connect/features/chat/domain/emoticons.dart';
import 'package:connect/features/chat/domain/message_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('trims whitespace and rejects an empty message', () {
    expect(MessageValidator.validate('   ').error, MessageValidator.emptyMessage);
    expect(MessageValidator.validate('').error, MessageValidator.emptyMessage);
    final trimmed = MessageValidator.validate('  hello  ');
    expect(trimmed.isValid, isTrue);
    expect(trimmed.text, 'hello');
    expect(trimmed.strippedEmoji, isFalse);
  });

  test('keeps intentional spacing when no emoji was removed', () {
    expect(MessageValidator.validate('hello  world').text, 'hello  world');
  });

  test('rejects text over 500 characters and accepts 500', () {
    expect(
      MessageValidator.validate('a' * 500).isValid,
      isTrue,
    );
    expect(
      MessageValidator.validate('a' * 501).error,
      MessageValidator.lengthMessage,
    );
    expect(MessageValidator.validate('あ' * 500).isValid, isTrue);
    expect(
      MessageValidator.validate('あ' * 501).error,
      MessageValidator.lengthMessage,
    );
    expect(MessageValidator.validate('  ${'b' * 500}  ').text, 'b' * 500);
  });

  test('strips emoji pictographs and blocks an emoji-only message', () {
    expect(MessageValidator.stripEmojiPictographs('hello 😀'), 'hello ');
    final mixed = MessageValidator.validate('hello 😀');
    expect(mixed.text, 'hello');
    expect(mixed.strippedEmoji, isTrue);

    final onlyEmoji = MessageValidator.validate('  😊  ');
    expect(onlyEmoji.isValid, isFalse);
    expect(onlyEmoji.error, MessageValidator.emojiMessage);

    expect(MessageValidator.validate('Go 🇺🇸 now').text, 'Go now');
    expect(MessageValidator.validate('Hi 👨‍👩‍👧 there').text, 'Hi there');
    expect(MessageValidator.validate('I ❤️ this').text, 'I this');
    expect(MessageValidator.validate('I <3 this').text, 'I <3 this');
  });

  test('strips attachment placeholders', () {
    final result = MessageValidator.validate('see \uFFFC this');
    expect(result.text, 'see this');
    expect(result.strippedEmoji, isTrue);
    expect(
      MessageValidator.validate('\uFFFC').error,
      MessageValidator.emojiMessage,
    );
  });

  test('allows ASCII emoticons and ordinary non-English text', () {
    for (final emoticon in asciiEmoticons) {
      final result = MessageValidator.validate('hi $emoticon');
      expect(result.isValid, isTrue, reason: emoticon);
      expect(result.text, 'hi $emoticon');
      expect(result.strippedEmoji, isFalse);
    }
    expect(
      MessageValidator.validate(asciiEmoticons.last).text,
      asciiEmoticons.last,
    );
    const plain = 'café Привет مرحبا 你好 한글 こんにちは ツ';
    expect(MessageValidator.validate(plain).text, plain);
    expect(MessageValidator.stripEmojiPictographs(plain), plain);
  });

  test('rejects a blocked phrase regardless of capitalization', () {
    expect(
      MessageValidator.validate('But on the contrary, this superstitious brat '
            'hatcht by the CACOZEALOUS fervour of a few private persons!').error,
      MessageValidator.harmfulMessage,
    );
  });

  test('does not match the phrase inside a longer word', () {
    expect(
      MessageValidator.validate('unfugacious').isValid,
      isTrue,
    );
  });

  test('rejects a blocked phrase surrounded by punctuation', () {
    expect(
      MessageValidator.validate('The perfect word for those special moments '
            'when something does not quite resemble pigeons, but is merely suggestive of them: PERISTERONIC!').error,
      MessageValidator.harmfulMessage,
    );
  });

  test('allows unrelated text', () {
    expect(
      MessageValidator.validate('Let’s have a nice conversation.').isValid,
      isTrue,
    );
  });
}
