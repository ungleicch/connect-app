import 'package:connect/app/connect_app.dart';
import 'package:connect/features/chat/data/in_memory_chat_repository.dart';
import 'package:connect/features/onboarding/data/geo_ip_service.dart';
import 'package:connect/features/onboarding/data/registration_repository.dart';
import 'package:connect/features/onboarding/domain/registration.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Scrolls the widget into view first. The test screen is only 800x600.
Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> typeInto(WidgetTester tester, String key, String text) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.enterText(finder, text);
  await tester.pump();
}

void main() {
  final now = DateTime.utc(2026, 12, 9, 20);

  /// Opens the app and taps Sign up. Stops on the country step.
  Future<InMemoryRegistrationRepository> start(
    WidgetTester tester, {
    String? detectedCountry = 'US',
    GeoIpService? geoIp,
  }) async {
    final chat = InMemoryChatRepository(clock: () => now, autoReply: false);
    addTearDown(chat.dispose);
    final registration = InMemoryRegistrationRepository();
    await tester.pumpWidget(
      ConnectApp(
        repository: chat,
        clock: () => now,
        registration: registration,
        geoIp: geoIp ?? FixedGeoIpService.single(detectedCountry),
      ),
    );
    await tapKey(tester, 'onboarding-signup');
    return registration;
  }

  Future<void> toTastes(WidgetTester tester, String avatarId) async {
    await tapKey(tester, 'country-continue');
    await tapKey(tester, 'avatar-$avatarId');
    await tapKey(tester, 'avatar-continue');
  }

  testWidgets('full sign up: country, avatar, tastes, profile saved', (
    tester,
  ) async {
    final registration = await start(tester);

    expect(find.text('United States'), findsOneWidget);
    expect(find.text('DETECTED FROM YOUR CONNECTION'), findsOneWidget);
    expect(find.text('No VPN or proxy detected.'), findsOneWidget);
    await tapKey(tester, 'country-continue');

    await tapKey(tester, 'avatar-avatar_optimist');
    expect(find.byKey(const Key('avatar-description')), findsOneWidget);
    await tapKey(tester, 'avatar-continue');

    await typeInto(tester, 'taste-book', '  The Little Prince ');
    await typeInto(tester, 'taste-song', 'Here Comes the Sun');
    await tapKey(tester, 'tastes-save');

    final user = registration.users.single;
    expect(user.avatarId, 'avatar_optimist');
    expect(user.displayName, 'Optimist');
    expect(user.countryCode, 'US');
    expect(user.accountHandle, startsWith('optimist_'));
    expect(user.favoriteBook, 'The Little Prince');
    expect(user.favoriteMovie, isNull);

    // Profile saved screen shows what the match will see.
    expect(find.text("You're all set"), findsOneWidget);
    expect(find.byKey(const Key('saved-name')), findsOneWidget);
    expect(find.text('The Little Prince'), findsOneWidget);
    expect(find.text('Here Comes the Sun'), findsOneWidget);
    expect(find.text('Skipped'), findsOneWidget);
    expect(find.text(user.accountHandle), findsNothing);

    await tapKey(tester, 'saved-next');
    expect(find.text("Today's match"), findsOneWidget);
    expect(find.text('Signed in as Optimist'), findsOneWidget);
  });

  testWidgets('avatar is required before continuing', (tester) async {
    await start(tester);
    await tapKey(tester, 'country-continue');

    final button = tester.widget<FilledButton>(
      find.byKey(const Key('avatar-continue')),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('Skip saves the profile with no tastes', (tester) async {
    final registration = await start(tester);
    await toTastes(tester, 'avatar_calm');
    await typeInto(tester, 'taste-book', 'Dune');
    await tapKey(tester, 'tastes-skip');

    final user = registration.users.single;
    expect(user.favoriteBook, isNull);
    expect(user.favoriteSong, isNull);
    expect(user.favoriteMovie, isNull);
    expect(find.text('Skipped'), findsNWidgets(3));
  });

  testWidgets('user can choose a different country with search', (
    tester,
  ) async {
    await start(tester);

    await tapKey(tester, 'country-change');
    expect(find.text('Choose country'), findsOneWidget);
    await typeInto(tester, 'country-search', 'ger');
    // Substring search, as in the manual: Germany, Algeria, Niger, Nigeria.
    expect(find.text('4 results'), findsOneWidget);
    expect(find.byKey(const Key('country-option-US')), findsNothing);
    await tapKey(tester, 'country-option-DE');
    expect(find.text('Confirm Germany'), findsOneWidget);
    await tapKey(tester, 'country-confirm');

    expect(find.text('Germany'), findsOneWidget);
    expect(find.text('CHOSEN BY YOU'), findsOneWidget);
    expect(find.text('No VPN or proxy detected.'), findsNothing);
  });

  testWidgets('VPN warning: turning it off and checking again', (
    tester,
  ) async {
    final geoIp = FixedGeoIpService(const [
      GeoIpResult(countryCode: 'NL', isProxy: true),
      GeoIpResult(countryCode: 'US', isProxy: false),
    ]);
    await start(tester, geoIp: geoIp);

    expect(find.text('VPN or proxy detected'), findsOneWidget);
    expect(find.textContaining('Netherlands', findRichText: true), findsOneWidget);
    await tapKey(tester, 'vpn-retry');

    expect(find.text('VPN or proxy detected'), findsNothing);
    expect(find.text('United States'), findsOneWidget);
    expect(find.text('No VPN or proxy detected.'), findsOneWidget);
  });

  testWidgets('VPN warning: picking the country from the list', (
    tester,
  ) async {
    await start(
      tester,
      geoIp: FixedGeoIpService.single('NL', isProxy: true),
    );

    await tapKey(tester, 'vpn-pick');
    await typeInto(tester, 'country-search', 'united states');
    await tapKey(tester, 'country-option-US');
    await tapKey(tester, 'country-confirm');

    expect(find.text('United States'), findsOneWidget);
    expect(find.text('CHOSEN BY YOU'), findsOneWidget);
    // The VPN exit country is never filled in for the user.
    expect(find.text('Netherlands'), findsNothing);
  });

  testWidgets('user picks a country when detection fails', (tester) async {
    await start(tester, detectedCountry: null);

    final blocked = tester.widget<FilledButton>(
      find.byKey(const Key('country-continue')),
    );
    expect(blocked.onPressed, isNull);

    await tapKey(tester, 'country-change');
    await typeInto(tester, 'country-search', 'argen');
    await tapKey(tester, 'country-option-AR');
    await tapKey(tester, 'country-confirm');

    expect(find.text('Argentina'), findsOneWidget);
    expect(find.text('CHOSEN BY YOU'), findsOneWidget);
  });

  test('there are eight preset avatars with unique ids', () {
    expect(avatarPresets, hasLength(8));
    expect(avatarPresets.map((a) => a.id).toSet(), hasLength(8));
  });

  test('blank tastes become null and long ones are cut', () {
    expect(RegistrationDraft.cleanTaste('   '), isNull);
    expect(RegistrationDraft.cleanTaste(' Dune '), 'Dune');
    expect(RegistrationDraft.cleanTaste('x' * 200), hasLength(maxTasteLength));
  });
}
