import 'package:material_ui/material_ui.dart';
import '../features/matching/data/matching_repository.dart';

import '../features/chat/data/app_translator.dart';
import '../features/chat/data/chat_repository.dart';
import '../features/chat/data/in_memory_chat_repository.dart';
import '../features/chat/domain/translator.dart';
import '../features/chat/presentation/connect_theme.dart';
import '../features/chat/presentation/home_screen.dart';
import '../features/onboarding/data/geo_ip_service.dart';
import '../features/onboarding/data/registration_repository.dart';
import '../features/onboarding/domain/registration.dart';
import '../features/onboarding/presentation/onboarding_flow.dart';

class ConnectApp extends StatefulWidget {
  const ConnectApp({
    super.key,
    this.repository,
    this.translator,
    this.startupError,
    this.clock,
    this.registration,
    this.geoIp,
    this.matchingRepository,
  });

  final ChatRepository? repository;
  final Translator? translator;
  final String? startupError;
  final DateTime Function()? clock;
  final MatchingRepository? matchingRepository;

  /// When set, a new user goes through UC1 onboarding before the home screen.
  final RegistrationRepository? registration;

  /// Country lookup for onboarding. Defaults to the free HTTP services.
  final GeoIpService? geoIp;

  @override
  State<ConnectApp> createState() => _ConnectAppState();
}

class _ConnectAppState extends State<ConnectApp> {
  ChatRepository? _repository;
  late final Translator _translator;
  late final bool _ownsRepository;
  RegisteredUser? _user;
  late final GeoIpService _geoIp = widget.geoIp ?? HttpGeoIpService();

  @override
  void initState() {
    super.initState();
    _ownsRepository = widget.repository == null && widget.startupError == null;
    _repository =
        widget.repository ??
        (_ownsRepository ? InMemoryChatRepository(clock: widget.clock) : null);
    _translator = widget.translator ?? buildTranslator();
  }

  @override
  void dispose() {
    if (_ownsRepository) {
      _repository?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repository = _repository;
    return MaterialApp(
      title: 'Connect',
      debugShowCheckedModeBanner: false,
      theme: buildConnectTheme(),
      home: widget.registration != null && _user == null
          ? OnboardingFlow(
              registration: widget.registration!,
              geoIp: _geoIp,
              onFinished: (user) => setState(() => _user = user),
            )
          : repository == null
          ? _StartupErrorScreen(
              message:
                  widget.startupError ?? 'The chat could not be opened.',
            )
          : HomeScreen(
              repository: repository,
              matchingRepository: widget.matchingRepository,
              translator: _translator,
              clock: widget.clock,
              currentUser: _user,
            ),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connect')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ),
    );
  }
}
