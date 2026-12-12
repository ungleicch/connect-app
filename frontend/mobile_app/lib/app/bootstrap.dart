import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/chat/data/app_translator.dart';
import '../features/chat/data/chat_repository.dart';
import '../features/chat/data/in_memory_chat_repository.dart';
import '../features/chat/data/supabase_chat_repository.dart';
import '../features/onboarding/data/registration_repository.dart';
import 'app_config.dart';
import 'connect_app.dart';

/// Picks the in-memory demo unless Supabase URL and anon key were provided.
Future<Widget> bootstrap() async {
  final config = AppConfig.fromEnvironment(
    readerLanguageCode:
        WidgetsBinding.instance.platformDispatcher.locale.languageCode,
  );
  final translator = buildTranslator(apiKey: config.translateApiKey);
  // Pass --dart-define=SKIP_ONBOARDING=true to go straight to the chat.
  const skipOnboarding = bool.fromEnvironment('SKIP_ONBOARDING');
  if (!config.hasSupabase) {
    final repository = InMemoryChatRepository(
      readerLanguageCode: config.readerLanguageCode,
      demoTimeControls: const bool.fromEnvironment('UC4_DEMO', defaultValue: true),
    );
    return ConnectApp(
      repository: repository,
      clock: repository.now,
      translator: translator,
      registration: skipOnboarding ? null : InMemoryRegistrationRepository(),
    );
  }

  try {
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabaseAnonKey,
    );
    final repository = await SupabaseChatRepository.open(
      client: Supabase.instance.client,
      sessionId: config.sessionId,
      userId: config.userId,
      readerLanguageCode: config.readerLanguageCode,
    );
    return ConnectApp(
      repository: repository,
      translator: translator,
      registration: skipOnboarding
          ? null
          : SupabaseRegistrationRepository(client: Supabase.instance.client),
    );
  } on ChatRepositoryException catch (error) {
    return ConnectApp(startupError: error.message, translator: translator);
  } on Object {
    return ConnectApp(
      startupError:
          'Could not open the Supabase session. Check SUPABASE_URL, SUPABASE_ANON_KEY, and SESSION_ID.',
      translator: translator,
    );
  }
}
