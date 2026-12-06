# Connect mobile app

Flutter client for CECS 491A Connect. This folder currently implements Use Case 3: a 24-hour text chat with ASCII emoticons and on-demand translation.

Other use cases (registration, daily matching, session close, and the harmful-content word list) are owned by other teammates and are not built here.

## Run the demo

No Supabase project and no API key are required.

```bash
cd frontend/mobile_app
flutter pub get
flutter run
```

The home screen opens a sample match with Yuki in Japan. Messages stay on the device. After you send one, a short scripted reply arrives. Translation uses the free MyMemory API, so a received message can be translated without a key.

## Run against Supabase

Pass the project URL and anon key at startup. Do not commit them.

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY \
  --dart-define=SESSION_ID=optional-session-uuid \
  --dart-define=USER_ID=optional-user-uuid \
  --dart-define=READER_LANGUAGE=en \
  --dart-define=TRANSLATE_API_KEY=optional-google-key
```

`SESSION_ID` picks one `match_sessions` row. If you omit it, the app loads the latest active session. `USER_ID` is the local reader. If you omit it, the app treats `user_a_id` as the local reader. The app does not create users, sessions, or messages except the ones you send from the composer.

For live updates while the chat is open, `messages` has to be in the `supabase_realtime` publication. `supabase/migrations/20261205190100_uc3_messages_realtime.sql` adds it if it is missing.

Translation calls Google Cloud Translation only when `TRANSLATE_API_KEY` is set. Otherwise it uses MyMemory. If Google fails, MyMemory is tried next.

## What UC3 covers

- Text-only messages. The composer has no photo or attachment control. Text is trimmed, empty notes are rejected, and the limit is 500 characters.
- An emoticon picker inserts ASCII emoticons such as `:)`, `<3`, and `¯\_(ツ)_/¯`. Unicode emoji pictographs are removed from outgoing messages. Normal non-English text is kept.
- The chat header counts down to `expires_at`. Under one hour the header warns you. When the time is up, or the session is not `active`, the composer closes, the screen says the chat ended, and sends are refused.
- Each received message has Translate. The first tap translates into the reader's language and stores the result in `message_translations`, one row per message and language. `translated_text` is also set for older code. The next tap shows the original again.

The database rule is in `supabase/migrations/20261205180000_uc3_chat_window.sql`. The app does not apply migrations. Apply them in order with the Supabase CLI or MCP. A trigger rejects inserts into `messages` when the session is missing, not active, or expired. A restrictive RLS policy carries the same check for when RLS is already on. The migration does not turn RLS on.

The phone and the database can disagree by a few seconds around the deadline. The trigger is the backstop.

`translated_text` is one column and the latest write wins, so the app reads translations from `message_translations` (`supabase/migrations/20261205190000_uc3_message_translations.sql`, unique on `message_id, target_lang`). A value in `translated_text` has no language attached and is not shown. If `message_translations` does not exist yet, messages still load and translations stay on the device for that session.

Material widgets come from `package:material_ui/material_ui.dart`. `material_ui` is a published pub.dev package (`material_ui: ^1.12.0` in `pubspec.yaml`, already in the scaffold). On Flutter 3.50 `package:flutter/material.dart` carries `@Deprecated('Use package:material_ui/material_ui.dart instead. ... deprecated after v3.47.0-0.0.pre.')`, so importing it fails a clean `flutter analyze`. The app keeps `material_ui`. Teams on a Flutter older than 3.47 would need `flutter/material.dart` instead.

## Checks

```bash
cd frontend/mobile_app
flutter analyze
flutter test
```
