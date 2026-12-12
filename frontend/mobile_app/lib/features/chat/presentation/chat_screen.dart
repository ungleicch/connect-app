import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/chat_repository.dart';
import '../data/in_memory_chat_repository.dart';
import '../domain/emoticons.dart';
import '../domain/message_validator.dart';
import '../domain/models.dart';
import '../domain/translator.dart';
import 'chat_controller.dart';
import 'connect_theme.dart';
import 'social_exchange_panel.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.repository,
    required this.translator,
    this.clock,
  });

  final ChatRepository repository;
  final Translator translator;
  final DateTime Function()? clock;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatController _controller;
  late final TextEditingController _input;
  Timer? _ticker;
  String? _error;
  var _emoticonsOpen = false;

  InMemoryChatRepository? get _demoRepository => switch (widget.repository) {
    final InMemoryChatRepository repository => repository,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    _controller = ChatController(
      repository: widget.repository,
      translator: widget.translator,
      clock: widget.clock ?? _demoRepository?.now,
    );
    _controller.start();
    _controller.addListener(_onController);
    _input = TextEditingController();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _onController() {
    if (!mounted) return;
    final banner = _controller.takeBanner();
    setState(() {});
    if (banner == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(banner)));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _controller.removeListener(_onController);
    _controller.dispose();
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text;
    setState(() => _error = null);
    final outcome = await _controller.send(text);
    if (!mounted) return;
    switch (outcome) {
      case SendAccepted(:final strippedEmoji):
        _input.clear();
        setState(() => _error = null);
        if (strippedEmoji) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Emoji were removed. ASCII emoticons are ok.'),
            ),
          );
        }
      case SendRejected(:final reason):
        setState(() => _error = reason);
    }
  }

  void _insertEmoticon(String emoticon) {
    final value = _input.value;
    final text = value.text;
    final selection = value.selection;
    final start = selection.start < 0 ? text.length : selection.start;
    final end = selection.end < 0 ? text.length : selection.end;
    final next = text.replaceRange(start, end, emoticon);
    _input.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: start + emoticon.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final demo = _demoRepository;
    final window = _controller.window;
    final partner = _controller.session.partner;
    final messages = _controller.messages;
    final country = partner.countryName;
    final countdown = window.countdownLabel;
    final subtitle = country.isEmpty ? countdown : '$country · $countdown';
    final countdownColor = window.showWarning
        ? ConnectColors.warning
        : ConnectColors.muted;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              partner.displayName,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Semantics(
              label: 'Time remaining $countdown',
              child: Text(
                subtitle,
                style: TextStyle(fontSize: 13, color: countdownColor),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (window.showWarning)
            const _WindowWarning(text: 'Less than an hour left in this chat.'),
          if (window.canSend && demo != null && demo.demoTimeControls)
            TextButton(
              onPressed: () => setState(() {
                _input.clear();
                FocusScope.of(context).unfocus();
                demo.advanceDemoTo(_controller.session.expiresAt);
              }),
              child: const Text('Demo: End chat now'),
            ),
          Expanded(
            child: messages.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Say hello. Messages are text only.',
                        style: TextStyle(color: ConnectColors.muted),
                      ),
                    ),
                  )
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[messages.length - 1 - index];
                      return _MessageTile(
                        message: message,
                        text: _controller.textFor(message),
                        mine: message.isMine(_controller.session.myUserId),
                        showingTranslation: _controller.isShowingTranslation(
                          message.messageId,
                        ),
                        translating: _controller.isTranslating(message.messageId),
                        onToggle: () =>
                            _controller.toggleTranslation(message.messageId),
                      );
                    },
                  ),
          ),
          if (window.canSend)
            _Composer(
              input: _input,
              sending: _controller.sending,
              emoticonsOpen: _emoticonsOpen,
              error: _error,
              onToggleEmoticons: () {
                setState(() => _emoticonsOpen = !_emoticonsOpen);
              },
              onPick: _insertEmoticon,
              onSend: _send,
            )
          else
            _EndedPanel(
              exchange: demo == null
                  ? null
                  : SocialExchangePanel(repository: demo),
            ),
        ],
      ),
    );
  }
}

class _WindowWarning extends StatelessWidget {
  const _WindowWarning({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: ConnectColors.warningSoft,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Text(
        text,
        style: const TextStyle(
          color: ConnectColors.warning,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EndedPanel extends StatelessWidget {
  const _EndedPanel({this.exchange});

  final Widget? exchange;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ColoredBox(
        key: const Key('chat-ended'),
        color: ConnectColors.warningSoft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Chat ended',
                style: TextStyle(
                  color: ConnectColors.warning,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'The 24-hour window is over. You can still read this thread.',
              ),
              if (exchange case final panel?) ...[
                const SizedBox(height: 12),
                panel,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.input,
    required this.sending,
    required this.emoticonsOpen,
    required this.error,
    required this.onToggleEmoticons,
    required this.onPick,
    required this.onSend,
  });

  final TextEditingController input;
  final bool sending;
  final bool emoticonsOpen;
  final String? error;
  final VoidCallback onToggleEmoticons;
  final ValueChanged<String> onPick;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ConnectColors.paper,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (emoticonsOpen)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < asciiEmoticons.length; i++)
                        OutlinedButton(
                          key: Key('emoticon-$i'),
                          onPressed: () => onPick(asciiEmoticons[i]),
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: Colors.white,
                            foregroundColor: ConnectColors.ink,
                            side: const BorderSide(color: ConnectColors.line),
                          ),
                          child: Text(asciiEmoticons[i]),
                        ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    key: const Key('emoticon-toggle'),
                    tooltip: 'Emoticons',
                    onPressed: onToggleEmoticons,
                    icon: const Icon(Icons.mood_outlined),
                  ),
                  Expanded(
                    child: TextField(
                      key: const Key('chat-input'),
                      controller: input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: MessageValidator.maxLength,
                      decoration: const InputDecoration(
                        hintText: 'Text only',
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('chat-send'),
                    tooltip: 'Send',
                    onPressed: sending ? null : onSend,
                    color: ConnectColors.accent,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: Text(
                    error!,
                    style: const TextStyle(color: ConnectColors.warning),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({
    required this.message,
    required this.text,
    required this.mine,
    required this.showingTranslation,
    required this.translating,
    required this.onToggle,
  });

  final ChatMessage message;
  final String text;
  final bool mine;
  final bool showingTranslation;
  final bool translating;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final align = mine ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bubbleColor = mine ? ConnectColors.accent : Colors.white;
    final textColor = mine ? Colors.white : ConnectColors.ink;
    final String label;
    if (translating) {
      label = 'Translating...';
    } else if (showingTranslation) {
      label = 'Show original';
    } else {
      label = 'Translate';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: align,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.78,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: bubbleColor,
                borderRadius: BorderRadius.circular(16),
                border: mine ? null : Border.all(color: ConnectColors.line),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  text,
                  style: TextStyle(color: textColor, fontSize: 16, height: 1.35),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            formatMessageTime(message.sentAt),
            style: const TextStyle(color: ConnectColors.muted, fontSize: 12),
          ),
          if (!mine)
            TextButton(
              onPressed: translating ? null : onToggle,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: ConnectColors.accent,
              ),
              child: Text(label),
            ),
        ],
      ),
    );
  }
}
