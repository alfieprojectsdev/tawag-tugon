import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'db_helper.dart';
import 'dialer.dart';
import 'directory.dart';
import 'env.dart';

// Palette from the redesign mock. Red is kept for 911 alone; navy marks
// every other "call" action. Category tints pair a light ground with a
// dark ink that passes 4.5:1 on it.
const _ground = Color(0xFFF4F5F7);
const _ink = Color(0xFF111418);
const _muted = Color(0xFF5B6270);
const _line = Color(0xFFE3E6EB);
const _red = Color(0xFFB3261E);
const _navy = Color(0xFF1F3A93);

/// When the bundled numbers were last checked (docs/NUMBERS-CHECK-2026-12.md).
const _checkedOn = '2 Dec 2026';

void main() {
  runApp(const TawagTugonApp());
}

class TawagTugonApp extends StatelessWidget {
  const TawagTugonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tawag-Tugon',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _navy),
        scaffoldBackgroundColor: _ground,
        useMaterial3: true,
      ),
      home: const SpeedDialScreen(),
    );
  }
}

class _CategoryStyle {
  final IconData icon;
  final Color tint;
  final Color ink;
  const _CategoryStyle(this.icon, this.tint, this.ink);
}

_CategoryStyle _styleFor(Map<String, dynamic> contact) {
  final name = (contact['name'] as String? ?? '').toLowerCase();
  switch (contact['category']) {
    case 'Emergency':
      return const _CategoryStyle(Icons.emergency, Color(0xFFFDECEA), _red);
    case 'Rescue':
      return const _CategoryStyle(Icons.support, Color(0xFFFFF1E5), Color(0xFFA64B00));
    case 'Medical':
      return const _CategoryStyle(Icons.medical_services, Color(0xFFEAF2FF), Color(0xFF1D4ED8));
    case 'Police':
      return const _CategoryStyle(Icons.local_police, Color(0xFFEEF0FF), Color(0xFF3730A3));
    case 'Fire':
      return const _CategoryStyle(Icons.local_fire_department, Color(0xFFFFF4E0), Color(0xFF9A5B00));
    case 'Barangay':
      return const _CategoryStyle(Icons.home, Color(0xFFE8F5EE), Color(0xFF1E6B45));
    case 'Traffic':
      return const _CategoryStyle(Icons.directions_car, Color(0xFFF1F1F4), Color(0xFF4B5060));
    case 'Social Welfare':
      return const _CategoryStyle(Icons.child_care, Color(0xFFF7ECFA), Color(0xFF7A2E8F));
    case 'Utility':
      if (name.contains('water')) {
        return const _CategoryStyle(Icons.water_drop, Color(0xFFE6F4FA), Color(0xFF0B6A8A));
      }
      if (name.contains('pldt')) {
        return const _CategoryStyle(Icons.phone_android, Color(0xFFF1F3F6), Color(0xFF475467));
      }
      return const _CategoryStyle(Icons.bolt, Color(0xFFFFF8DB), Color(0xFF7A5A00));
    default:
      return const _CategoryStyle(Icons.call, Color(0xFFF1F3F6), Color(0xFF475467));
  }
}

class SpeedDialScreen extends StatefulWidget {
  const SpeedDialScreen({super.key});

  @override
  State<SpeedDialScreen> createState() => _SpeedDialScreenState();
}

class _SpeedDialScreenState extends State<SpeedDialScreen> {
  List<Map<String, dynamic>> _contacts = [];
  bool _isLoading = true;
  bool _isSyncing = false;

  static const _channel = MethodChannel('tawag_tugon/dialer');

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData() async {
    final contactsData = await DatabaseHelper.instance.getContacts();
    setState(() {
      _contacts = contactsData;
      _isLoading = false;
    });
  }

  // Pulls the contact list from the API. Offline-first: any failure, or a
  // response with no contacts, keeps the bundled/cached list untouched. The
  // list stays on screen while this runs (a thin bar shows progress), since
  // the server is often unreachable and the timeout is 8 s.
  Future<void> _syncWithServer() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    final manifestUrl =
        'http://${Env.serverIp}:8000/api/v1/public/qc/manifest';

    try {
      final response = await http
          .get(Uri.parse(manifestUrl))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        final List<dynamic> items = body['contacts'] ?? [];
        if (items.isEmpty) {
          throw const FormatException('manifest has no contacts');
        }
        await DatabaseHelper.instance.replaceContacts([
          for (final item in items)
            {
              'name': item['name'],
              'phone_number': item['phone_number'],
              'extension': item['extension'],
              'ext_pauses': item['ext_pauses'] ?? defaultExtPauses,
              'note': item['note'],
              'category': item['category'] ?? 'General',
              'priority': item['priority'] ?? 0,
              'protocol': item['protocol'] ?? 'tel',
              'tenant_id': item['tenant_id'] ?? 1,
            },
        ]);
        debugPrint('Synced ${items.length} contacts.');
      } else {
        debugPrint('Manifest server error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Sync failed, keeping offline list: $e');
    }

    await _refreshData();
    if (mounted) setState(() => _isSyncing = false);
  }

  Future<void> _dial(Map<String, dynamic> contact) async {
    HapticFeedback.selectionClick();
    final dialString = buildDialString(
      contact['phone_number'] as String,
      extension: contact['extension'] as String?,
      pauses: (contact['ext_pauses'] as int?) ?? defaultExtPauses,
    );
    // Opens the dialer pre-filled (no CALL_PHONE permission). Commas are
    // kept, so the dialer sends the local by itself once the PBX answers.
    // On Android, MainActivity sends it straight to the default dialer so
    // Viber/Zoom don't trigger an "Open with" chooser.
    try {
      final opened = await _channel.invokeMethod<bool>('dial', {
        'number': dialString,
      });
      if (opened == true) return;
    } catch (e) {
      debugPrint('Dialer channel failed, falling back to tel: link: $e');
    }

    // Don't gate on canLaunchUrl: with Android 11+ package visibility it
    // reports false even when a handler exists.
    try {
      await launchUrl(Uri(scheme: 'tel', path: dialString));
    } catch (e) {
      debugPrint('Could not launch dialer for $dialString: $e');
    }
  }

  /// "(02) 8988-4242 local 8038": what Copy and Share hand to people.
  String _plainNumber(Map<String, dynamic> contact) {
    final number = contact['phone_number'] as String;
    final local = localFor(number, contact['extension'] as String?);
    final trunk = splitLocal(number).trunk;
    return local == null ? trunk : '$trunk local $local';
  }

  Future<void> _copy(Map<String, dynamic> contact) async {
    await Clipboard.setData(ClipboardData(text: _plainNumber(contact)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Number copied')),
    );
  }

  Future<void> _share(Map<String, dynamic> contact) async {
    final text = '${contact['name']}: ${_plainNumber(contact)}';
    bool? shared;
    try {
      shared = await _channel.invokeMethod<bool>('share', {'text': text});
    } catch (e) {
      debugPrint('Share failed: $e');
    }
    if (shared == true) return;
    await Clipboard.setData(ClipboardData(text: _plainNumber(contact)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Couldn't open sharing. Number copied instead.")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: const Border(bottom: BorderSide(color: _line)),
        titleSpacing: 20,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tawag-Tugon',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: _ink),
            ),
            Text(
              'Quezon City · UP BLISS, Brgy San Vicente',
              style: TextStyle(fontSize: 13, color: _muted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Update numbers',
            icon: const Icon(Icons.sync, color: _ink),
            onPressed: _syncWithServer,
          ),
          const SizedBox(width: 8),
        ],
        bottom: _isSyncing
            ? const PreferredSize(
                preferredSize: Size.fromHeight(3),
                child: LinearProgressIndicator(minHeight: 3),
              )
            : null,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildDirectory(),
    );
  }

  Widget _buildDirectory() {
    if (_contacts.isEmpty) {
      return const Center(
        child: Text('No contacts yet. Tap the Sync icon to download them.'),
      );
    }
    final directory = buildDirectory(_contacts);
    final hero = directory.hero;

    // Android 15+ draws edge-to-edge, and a ListView given its own padding
    // doesn't add the system navigation bar's inset, so add it here or the
    // footer ends up behind the nav bar.
    final insets = MediaQuery.paddingOf(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(16 + insets.left, 16, 16 + insets.right, 28 + insets.bottom),
      children: [
        if (hero.isNotEmpty) _heroTile(hero[0], filled: _red, height: 92, bigFont: 40),
        if (hero.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _heroTile(hero[1], filled: _navy, height: 88, bigFont: 30)),
              if (hero.length > 2) ...[
                const SizedBox(width: 10),
                Expanded(child: _heroTile(hero[2], filled: null, height: 88, bigFont: 30)),
              ],
            ],
          ),
        ],
        for (final group in directory.groups) _groupSection(group),
        const SizedBox(height: 20),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Saved on this phone. Works without signal or data.\n'
            'Press and hold a number to copy or share it.\n'
            'Numbers last checked $_checkedOn.',
            style: TextStyle(fontSize: 12, height: 1.5, color: _muted),
          ),
        ),
      ],
    );
  }

  /// A big button. Short hotlines (911, 122) show the number large; longer
  /// numbers show the name large with the number under it.
  Widget _heroTile(
    Map<String, dynamic> contact, {
    required Color? filled,
    required double height,
    required double bigFont,
  }) {
    final name = contact['name'] as String;
    final number = contact['phone_number'] as String;
    final local = localFor(number, contact['extension'] as String?);
    final shortHotline =
        local == null && number.replaceAll(RegExp(r'\D'), '').length <= 5;
    final fg = filled == null ? _ink : Colors.white;
    final sub = filled == null ? _muted : Colors.white;

    final List<Widget> lines = shortHotline
        ? [
            Text(number, style: TextStyle(fontSize: bigFont, fontWeight: FontWeight.w800, height: 1, color: fg)),
            const SizedBox(height: 4),
            Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: fg)),
          ]
        : [
            Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.2, color: fg)),
            const SizedBox(height: 2),
            Text(
              local == null ? splitLocal(number).trunk : '${splitLocal(number).trunk} · local $local',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: sub),
            ),
            if (local != null)
              Text('Local dialed for you',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: filled == null ? _navy : fg)),
          ];

    return Semantics(
      button: true,
      label: 'Call $name, ${_plainNumber(contact)}',
      onLongPressHint: 'Details, copy and share',
      // excludeSemantics drops the InkWell's own actions, so restate them
      // here or TalkBack's double-tap does nothing.
      onTap: () => _dial(contact),
      onLongPress: () => _showDetail(contact),
      excludeSemantics: true,
      child: Material(
        color: filled ?? Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: filled == null ? const BorderSide(color: _navy, width: 2) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _dial(contact),
          onLongPress: () => _showDetail(contact),
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: lines,
                  ),
                ),
                if (shortHotline && bigFont >= 40) Icon(Icons.call, color: fg, size: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _groupSection(DirectoryGroup group) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Semantics(
              header: true,
              child: Text(
                group.title.toUpperCase(),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.5, color: _muted),
              ),
            ),
          ),
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: _line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < group.contacts.length; i++) ...[
                  if (i > 0) const Divider(height: 1, thickness: 1, color: Color(0xFFEEF0F3)),
                  _contactRow(group.contacts[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _contactRow(Map<String, dynamic> contact) {
    final number = contact['phone_number'] as String;
    final extension = contact['extension'] as String?;
    final local = localFor(number, extension);
    final note = (contact['note'] as String?) ?? '';
    final style = _styleFor(contact);

    return Semantics(
      button: true,
      label: 'Call ${contact['name']}, ${_plainNumber(contact)}',
      onLongPressHint: 'Details, copy and share',
      onTap: () => _dial(contact),
      onLongPress: () => _showDetail(contact),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _dial(contact),
        onLongPress: () => _showDetail(contact),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: style.tint, borderRadius: BorderRadius.circular(12)),
                  child: Icon(style.icon, color: style.ink, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(contact['name'] as String,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _ink)),
                      const SizedBox(height: 2),
                      Text(displayNumber(number, extension),
                          style: const TextStyle(fontSize: 14, color: _muted)),
                      if (local != null)
                        const Text('Local dialed for you',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _navy)),
                      if (note.isNotEmpty)
                        Text(note, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _navy)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(color: _navy, shape: BoxShape.circle),
                  child: const Icon(Icons.call, color: Colors.white, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDetail(Map<String, dynamic> contact) {
    HapticFeedback.mediumImpact();
    final number = contact['phone_number'] as String;
    final local = localFor(number, contact['extension'] as String?);
    final note = (contact['note'] as String?) ?? '';
    final pauses = (contact['ext_pauses'] as int?) ?? defaultExtPauses;
    final style = _styleFor(contact);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: style.tint, borderRadius: BorderRadius.circular(14)),
                    child: Icon(style.icon, color: style.ink, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(contact['name'] as String,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _ink)),
                        Text(contact['category'] as String? ?? '',
                            style: const TextStyle(fontSize: 13, color: _muted)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: _ground, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(splitLocal(number).trunk,
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: _ink)),
                    if (local != null)
                      Text('Local $local',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _navy)),
                    if (note.isNotEmpty)
                      Text(note, style: const TextStyle(fontSize: 14, color: _muted)),
                  ],
                ),
              ),
              if (local != null) ...[
                const SizedBox(height: 18),
                const Text('HOW THIS CALL WORKS',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.5, color: _muted)),
                const SizedBox(height: 8),
                Text(
                  '1. Your phone rings the trunkline.\n'
                  '${pauses > 0 ? '2. When the recording answers, it waits about ${pauses * 3} seconds.' : '2. When the recording asks for the local, tap the send button in your dialer.'}\n'
                  '3. It dials local $local for you. No need to ask the operator.',
                  style: const TextStyle(fontSize: 14, height: 1.5, color: _ink),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _red,
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _dial(contact);
                },
                icon: const Icon(Icons.call),
                label: const Text('Call'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: _ink,
                        side: const BorderSide(color: Color(0xFFD5D9E0)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _copy(contact);
                      },
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copy number'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: _ink,
                        side: const BorderSide(color: Color(0xFFD5D9E0)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _share(contact);
                      },
                      icon: const Icon(Icons.share, size: 18),
                      label: const Text('Share to chat'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Numbers last checked $_checkedOn.',
                  style: TextStyle(fontSize: 12, color: _muted)),
            ],
          ),
        ),
      ),
    );
  }
}
