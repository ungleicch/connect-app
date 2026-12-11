import 'package:material_ui/material_ui.dart';

import '../../chat/domain/country_labels.dart';
import '../../chat/presentation/connect_theme.dart';
import '../data/geo_ip_service.dart';
import '../data/registration_repository.dart';
import '../domain/registration.dart';
import 'avatar_image.dart';

enum _Step { welcome, country, avatar, tastes, saved }

/// Number of segments in the progress bar, as in the user manual.
const int _totalSteps = 7;

/// UC1: Sign up, confirm country, pick avatar, optional tastes, profile saved.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({
    super.key,
    required this.registration,
    required this.geoIp,
    required this.onFinished,
  });

  final RegistrationRepository registration;
  final GeoIpService geoIp;

  /// Called from "Next: connect Telegram" on the Profile saved screen.
  final ValueChanged<RegisteredUser> onFinished;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  var _step = _Step.welcome;

  var _detecting = false;
  var _detectionDone = false;
  GeoIpResult? _lookup;
  String? _countryCode;
  var _chosenManually = false;

  String? _avatarId;

  final _book = TextEditingController();
  final _song = TextEditingController();
  final _movie = TextEditingController();

  var _saving = false;
  String? _error;
  RegisteredUser? _savedUser;

  @override
  void dispose() {
    _book.dispose();
    _song.dispose();
    _movie.dispose();
    super.dispose();
  }

  void _goTo(_Step step) {
    setState(() {
      _step = step;
      _error = null;
    });
    if (step == _Step.country && !_detectionDone && !_detecting) {
      _detectCountry();
    }
  }

  void _back() {
    final previous = switch (_step) {
      _Step.country => _Step.welcome,
      _Step.avatar => _Step.country,
      _Step.tastes => _Step.avatar,
      _ => _step,
    };
    _goTo(previous);
  }

  // ---------- Country (491A-36) ----------

  Future<void> _detectCountry() async {
    setState(() {
      _detecting = true;
      _error = null;
    });
    GeoIpResult result;
    try {
      result = await widget.geoIp.lookup();
    } on Object {
      result = const GeoIpResult(countryCode: null);
    }
    if (!mounted) return;
    setState(() {
      _detecting = false;
      _detectionDone = true;
      _lookup = result;
      // A VPN exit country is not trusted, so it is never filled in.
      if (!result.vpnDetected && result.countryCode != null) {
        _countryCode = result.countryCode;
        _chosenManually = false;
      }
    });
    if (result.vpnDetected) await _showVpnWarning(result.countryCode);
  }

  /// UC19: the connection looks like a VPN or proxy.
  Future<void> _showVpnWarning(String? exitCountry) async {
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _VpnDialog(exitCountry: exitCountry),
    );
    if (!mounted) return;
    if (choice == 'retry') {
      await _detectCountry();
    } else if (choice == 'pick') {
      await _pickCountry();
    }
  }

  Future<void> _pickCountry() async {
    final picked = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) => _CountryPickerPage(initialCode: _countryCode),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _countryCode = picked;
      _chosenManually = true;
    });
  }

  // ---------- Save (491A-35, 37, 38) ----------

  Future<void> _save({required bool skipTastes}) async {
    final country = _countryCode;
    final avatar = _avatarId;
    if (country == null || avatar == null || _saving) return;
    final draft = RegistrationDraft(
      countryCode: country,
      avatarId: avatar,
      favoriteBook: skipTastes ? null : RegistrationDraft.cleanTaste(_book.text),
      favoriteSong: skipTastes ? null : RegistrationDraft.cleanTaste(_song.text),
      favoriteMovie: skipTastes
          ? null
          : RegistrationDraft.cleanTaste(_movie.text),
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final user = await widget.registration.register(draft);
      if (!mounted) return;
      setState(() {
        _savedUser = user;
        _step = _Step.saved;
      });
    } on RegistrationException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } on Object {
      if (!mounted) return;
      setState(() => _error = 'Could not create your account. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ---------- Layout ----------

  @override
  Widget build(BuildContext context) {
    final canGoBack =
        !_saving && _step != _Step.welcome && _step != _Step.saved;
    final (title, progress, children, footer) = switch (_step) {
      _Step.welcome => ('Connect', 0, _welcome(context), _welcomeFooter()),
      _Step.country => ('Your country', 4, _country(context), _countryFooter()),
      _Step.avatar => ('Choose avatar', 5, _avatar(context), _avatarFooter()),
      _Step.tastes => ('Your tastes', 6, _tastes(context), _tastesFooter()),
      _Step.saved => ('Profile saved', 7, _saved(context), _savedFooter()),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: false,
        leading: canGoBack
            ? IconButton(
                key: const Key('onboarding-back'),
                icon: const Icon(Icons.chevron_left),
                onPressed: _back,
              )
            : null,
        actions: [
          if (_step == _Step.tastes)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: OutlinedButton(
                key: const Key('tastes-skip'),
                onPressed: _saving ? null : () => _save(skipTastes: true),
                child: const Text('Skip'),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (progress > 0) _ProgressBar(filled: progress),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                children: children,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: footer,
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepLabel(BuildContext context, String text) {
    return Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: ConnectColors.muted,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _heading(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _body(BuildContext context, String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
        color: ConnectColors.muted,
      ),
    );
  }

  Widget _card({Key? key, required Widget child}) {
    return DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ConnectColors.line),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  Widget _primaryButton({
    required Key key,
    required String label,
    required VoidCallback? onPressed,
    bool busy = false,
  }) {
    return FilledButton(
      key: key,
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label),
    );
  }

  // ---------- Welcome ----------

  List<Widget> _welcome(BuildContext context) {
    return [
      const SizedBox(height: 24),
      _heading(context, 'Meet one new person a day, anywhere in the world.'),
      const SizedBox(height: 8),
      _body(
        context,
        'No email, no name, no password. You get an anonymous account, '
        'pick an avatar, and you are in.',
      ),
    ];
  }

  Widget _welcomeFooter() => _primaryButton(
    key: const Key('onboarding-signup'),
    label: 'Sign up',
    onPressed: () => _goTo(_Step.country),
  );

  // ---------- Country ----------

  List<Widget> _country(BuildContext context) {
    final code = _countryCode;
    final lookup = _lookup;
    final Widget content;
    if (_detecting) {
      content = const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Checking your connection...'),
          ],
        ),
      );
    } else if (code == null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _body(
            context,
            lookup?.vpnDetected == true
                ? 'Pick your country from the list.'
                : "We couldn't detect your country. Try again or pick it "
                      'from the list.',
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            key: const Key('country-retry'),
            onPressed: _detectCountry,
            child: const Text('Check again'),
          ),
        ],
      );
    } else {
      content = _card(
        key: const Key('country-card'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _chosenManually ? 'CHOSEN BY YOU' : 'DETECTED FROM YOUR CONNECTION',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: ConnectColors.muted,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _CountryCodeChip(code: code),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    countryNameFor(code),
                    key: const Key('country-name'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (!_chosenManually) ...[
              const SizedBox(height: 16),
              lookup?.isProxy == false
                  ? const _StatusBox(
                      key: Key('vpn-clear'),
                      icon: Icons.check,
                      text: 'No VPN or proxy detected.',
                      color: Color(0xFF2F7A4A),
                      background: Color(0xFFE6F2EA),
                    )
                  : const _StatusBox(
                      key: Key('vpn-unknown'),
                      icon: Icons.info_outline,
                      text: "Couldn't check for a VPN. You can still continue.",
                      color: ConnectColors.muted,
                      background: Color(0xFFEDEAE4),
                    ),
            ],
          ],
        ),
      );
    }

    return [
      _stepLabel(context, 'Step 3 · Country'),
      _heading(context, 'Where do you live?'),
      _body(
        context,
        "Your partner will see your country. It's the only location we share.",
      ),
      const SizedBox(height: 20),
      content,
    ];
  }

  Widget _countryFooter() {
    final hasCountry = _countryCode != null && !_detecting;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _primaryButton(
          key: const Key('country-continue'),
          label: "Yes, that's my country",
          onPressed: hasCountry ? () => _goTo(_Step.avatar) : null,
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          key: const Key('country-change'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _detecting ? null : _pickCountry,
          child: Text(
            hasCountry ? 'Choose a different country' : 'Choose my country',
          ),
        ),
      ],
    );
  }

  // ---------- Avatar (491A-37) ----------

  List<Widget> _avatar(BuildContext context) {
    final selected = _avatarId == null ? null : avatarById(_avatarId!);
    return [
      _stepLabel(context, 'Step 4 · Avatar'),
      _heading(context, 'Pick your avatar'),
      _body(context, 'Preset avatars only. No custom pictures.'),
      const SizedBox(height: 20),
      GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 8,
        childAspectRatio: 0.72,
        children: [
          for (final preset in avatarPresets)
            _AvatarTile(
              key: Key('avatar-${preset.id}'),
              preset: preset,
              selected: preset.id == _avatarId,
              onTap: () => setState(() => _avatarId = preset.id),
            ),
        ],
      ),
      const SizedBox(height: 16),
      if (selected != null)
        _card(
          key: const Key('avatar-description'),
          child: Row(
            children: [
              AvatarImage(preset: selected, size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selected.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${selected.description} Your partner sees this avatar '
                      'and name next to your country.',
                      style: const TextStyle(color: ConnectColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ];
  }

  Widget _avatarFooter() => _primaryButton(
    key: const Key('avatar-continue'),
    label: 'Continue',
    onPressed: _avatarId == null ? null : () => _goTo(_Step.tastes),
  );

  // ---------- Tastes (491A-38) ----------

  List<Widget> _tastes(BuildContext context) {
    final error = _error;
    return [
      _stepLabel(context, 'Step 5 · Tastes'),
      _heading(context, 'A few favorites'),
      _body(
        context,
        'Shown to your match as conversation starters, and used on theme days.',
      ),
      const SizedBox(height: 20),
      _tasteField(
        key: const Key('taste-book'),
        controller: _book,
        icon: Icons.bookmark_border,
        label: 'Favorite book',
        hint: 'e.g. The Little Prince',
      ),
      const SizedBox(height: 16),
      _tasteField(
        key: const Key('taste-song'),
        controller: _song,
        icon: Icons.music_note_outlined,
        label: 'Favorite song',
        hint: 'e.g. Here Comes the Sun',
      ),
      const SizedBox(height: 16),
      _tasteField(
        key: const Key('taste-movie'),
        controller: _movie,
        icon: Icons.movie_outlined,
        label: 'Favorite movie',
        hint: 'e.g. Spirited Away',
      ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(
            error,
            style: const TextStyle(color: ConnectColors.warning),
          ),
        ),
    ];
  }

  Widget _tastesFooter() => _primaryButton(
    key: const Key('tastes-save'),
    label: 'Save profile',
    busy: _saving,
    onPressed: () => _save(skipTastes: false),
  );

  Widget _tasteField({
    required Key key,
    required TextEditingController controller,
    required IconData icon,
    required String label,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const Text(
              'optional',
              style: TextStyle(color: ConnectColors.muted, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          key: key,
          controller: controller,
          maxLength: maxTasteLength,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(hintText: hint, counterText: ''),
        ),
      ],
    );
  }

  // ---------- Profile saved ----------

  List<Widget> _saved(BuildContext context) {
    final user = _savedUser;
    if (user == null) return const [];
    final avatar = avatarById(user.avatarId);
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFE3F1E7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.check, color: Color(0xFF2F7A4A)),
        ),
      ),
      const SizedBox(height: 16),
      _heading(context, "You're all set"),
      _body(context, 'This is everything your daily match will see.'),
      const SizedBox(height: 20),
      _card(
        key: const Key('saved-summary'),
        child: Column(
          children: [
            Row(
              children: [
                if (avatar != null) AvatarImage(preset: avatar, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName,
                        key: const Key('saved-name'),
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: ConnectColors.line),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              user.countryCode,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              countryNameFor(user.countryCode),
                              style: const TextStyle(color: ConnectColors.muted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _summaryRow('Book', user.favoriteBook),
            const Divider(height: 1),
            _summaryRow('Song', user.favoriteSong),
            const Divider(height: 1),
            _summaryRow('Movie', user.favoriteMovie),
          ],
        ),
      ),
      const SizedBox(height: 16),
      DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFEDEAE4),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Padding(
          padding: EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline, size: 18, color: ConnectColors.muted),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Never shown: your account ID, recovery key, or anything '
                  'else on this device.',
                  style: TextStyle(color: ConnectColors.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _summaryRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: ConnectColors.muted)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value ?? 'Skipped',
              textAlign: TextAlign.right,
              style: TextStyle(
                color: value == null ? ConnectColors.muted : ConnectColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _savedFooter() => _primaryButton(
    key: const Key('saved-next'),
    label: 'Next: connect Telegram',
    onPressed: () {
      final user = _savedUser;
      if (user != null) widget.onFinished(user);
    },
  );
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.filled});

  final int filled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
      child: Row(
        children: [
          for (var i = 0; i < _totalSteps; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: i < filled ? ConnectColors.ink : ConnectColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AvatarTile extends StatelessWidget {
  const _AvatarTile({
    super.key,
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AvatarPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => AvatarImage(
                    preset: preset,
                    size: constraints.biggest.shortestSide,
                    selected: selected,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                preset.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? ConnectColors.ink : ConnectColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two-letter code in a small box, as in the user manual.
class _CountryCodeChip extends StatelessWidget {
  const _CountryCodeChip({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1EEE8),
        border: Border.all(color: ConnectColors.line),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        code,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: ConnectColors.muted,
        ),
      ),
    );
  }
}

class _StatusBox extends StatelessWidget {
  const _StatusBox({
    super.key,
    required this.icon,
    required this.text,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: TextStyle(color: color))),
          ],
        ),
      ),
    );
  }
}

/// UC19 warning. Returns 'retry' or 'pick'.
class _VpnDialog extends StatelessWidget {
  const _VpnDialog({required this.exitCountry});

  final String? exitCountry;

  @override
  Widget build(BuildContext context) {
    final exit = exitCountry == null ? null : countryNameFor(exitCountry!);
    const muted = TextStyle(color: ConnectColors.muted, height: 1.4);
    return AlertDialog(
      key: const Key('vpn-dialog'),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFFBEFD9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.lock_outline, color: Color(0xFFB7791F)),
          ),
          const SizedBox(height: 16),
          const Text(
            'VPN or proxy detected',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (exit != null)
            Text.rich(
              TextSpan(
                style: muted,
                children: [
                  const TextSpan(text: 'Your connection appears to come from '),
                  TextSpan(
                    text: exit,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ConnectColors.ink,
                    ),
                  ),
                  const TextSpan(
                    text: ". That may be your VPN's exit location, not your "
                        'country.',
                  ),
                ],
              ),
            )
          else
            const Text(
              'Your connection looks like it goes through a VPN or proxy, so '
              'we cannot tell your country.',
              style: muted,
            ),
          const SizedBox(height: 12),
          const Text(
            'Turn your VPN off and check again, or pick your country yourself.',
            style: muted,
          ),
        ],
      ),
      actionsOverflowDirection: VerticalDirection.down,
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const Key('vpn-retry'),
            onPressed: () => Navigator.of(context).pop('retry'),
            child: const Text('I turned it off, check again'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            key: const Key('vpn-pick'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () => Navigator.of(context).pop('pick'),
            child: const Text('Pick my country from the list'),
          ),
        ),
      ],
    );
  }
}

/// Full-screen searchable country list (use case extension 3a).
/// Returns the chosen code from the Confirm button.
class _CountryPickerPage extends StatefulWidget {
  const _CountryPickerPage({this.initialCode});

  final String? initialCode;

  @override
  State<_CountryPickerPage> createState() => _CountryPickerPageState();
}

class _CountryPickerPageState extends State<_CountryPickerPage> {
  final _search = TextEditingController();
  final _all = knownCountryCodes();
  var _query = '';
  late String? _selected = widget.initialCode;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final codes = q.isEmpty
        ? _all
        : _all
              .where(
                (code) =>
                    countryNameFor(code).toLowerCase().contains(q) ||
                    code.toLowerCase() == q,
              )
              .toList();
    final selected = _selected;

    return Scaffold(
      appBar: AppBar(title: const Text('Choose country')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: TextField(
                key: const Key('country-search'),
                controller: _search,
                autofocus: true,
                autocorrect: false,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search countries',
                  suffixText: q.isEmpty
                      ? null
                      : '${codes.length} ${codes.length == 1 ? 'result' : 'results'}',
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  if (codes.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'No country matches that search.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ConnectColors.line),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < codes.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            ListTile(
                              key: Key('country-option-${codes[i]}'),
                              leading: _CountryCodeChip(code: codes[i]),
                              title: Text(countryNameFor(codes[i])),
                              trailing: codes[i] == selected
                                  ? const Icon(Icons.check)
                                  : null,
                              onTap: () =>
                                  setState(() => _selected = codes[i]),
                            ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Text(
                    'Type to search the full list of countries and territories.',
                    style: TextStyle(color: ConnectColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: FilledButton(
                key: const Key('country-confirm'),
                onPressed: selected == null
                    ? null
                    : () => Navigator.of(context).pop(selected),
                child: Text(
                  selected == null
                      ? 'Confirm'
                      : 'Confirm ${countryNameFor(selected)}',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
