import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'db_helper.dart';
import 'dialer.dart';
import 'env.dart';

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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0033A0)),
        useMaterial3: true,
      ),
      home: const SpeedDialScreen(),
    );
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

  // Pulls the contact list from the API. Offline-first: any failure keeps
  // the bundled/cached list untouched.
  Future<void> _syncWithServer() async {
    setState(() => _isLoading = true);
    final manifestUrl =
        'http://${Env.serverIp}:8000/api/v1/public/qc/manifest';

    try {
      final response = await http
          .get(Uri.parse(manifestUrl))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        final List<dynamic> items = body['contacts'] ?? [];
        await DatabaseHelper.instance.replaceContacts([
          for (final item in items)
            {
              'name': item['name'],
              'phone_number': item['phone_number'],
              'extension': item['extension'],
              'ext_pauses': item['ext_pauses'] ?? defaultExtPauses,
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
      final opened = await _dialerChannel.invokeMethod<bool>('dial', {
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

  static const _dialerChannel = MethodChannel('tawag_tugon/dialer');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Emergency Contacts',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(icon: const Icon(Icons.sync), onPressed: _syncWithServer),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContacts(),
    );
  }

  Widget _buildContacts() {
    if (_contacts.isEmpty) {
      return const Center(
        child: Text('No contacts yet. Tap the Sync icon to download them.'),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: _contacts.length,
      itemBuilder: (context, index) => _buildContactCard(_contacts[index]),
    );
  }

  Widget _buildContactCard(Map<String, dynamic> contact) {
    final number = contact['phone_number'] as String;
    final extension = contact['extension'] as String?;
    final hasLocal = localFor(number, extension) != null;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () => _dial(contact),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Colors.blue[700]!.withValues(alpha: 0.1),
          child: Icon(Icons.local_police, color: Colors.blue[700]),
        ),
        title: Text(
          contact['name'] as String,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          hasLocal
              ? '${displayNumber(number, extension)}\nLocal is dialed for you'
              : number,
        ),
        isThreeLine: hasLocal,
        trailing: const Icon(Icons.call, color: Colors.green),
      ),
    );
  }
}
