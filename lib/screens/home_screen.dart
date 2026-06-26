import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rivium_chat/rivium_chat.dart' hide ConnectionState;
import 'package:rivium_chat_ui/rivium_chat_ui.dart';
import '../models/contact.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Room>> _roomsFuture;

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  void _loadRooms() {
    final chatService = context.read<ChatService>();
    setState(() {
      _roomsFuture = chatService.client.listRooms();
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatService = context.watch<ChatService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: _showSearchUserDialog,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              chatService.disconnect();
              final userBox = Hive.box('user_box');
              await userBox.clear();
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => LoginScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: SizedBox(),
    );
  }

  // ─── Search / New Chat ────────────────────────────────────────────────────

  void _showSearchUserDialog() {
    final _searchController = TextEditingController();
    // Pre-load saved contacts
    List<Contact> _results = Contact.loadAll();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('New Chat'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Search field ──────────────────────────────
                    TextField(
                      controller: _searchController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Enter username',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) {
                        // Show matching saved contacts as the user types
                        setStateDialog(() {
                          _results = value.trim().isEmpty
                              ? Contact.loadAll()
                              : Contact.search(value.trim());
                        });
                      },
                    ),
                    const SizedBox(height: 8),

                    // ── Saved contacts list ───────────────────────
                    if (_results.isNotEmpty) ...[
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(top: 8, bottom: 4),
                          child: Text(
                            'Saved contacts',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 200),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: _results.length,
                          itemBuilder: (_, i) {
                            final contact = _results[i];
                            return ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                child: Text(
                                  contact.name.isNotEmpty
                                      ? contact.name[0].toUpperCase()
                                      : '?',
                                ),
                              ),
                              title: Text(contact.name),
                              subtitle: Text('@${contact.id}'),
                              onTap: () {
                                Navigator.pop(dialogContext);
                                _startChat(
                                  contactExternalId: contact.id,
                                  displayName: contact.name,
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final username = _searchController.text.trim();
                    if (username.isNotEmpty) {
                      Navigator.pop(dialogContext);
                      _startChat(
                        contactExternalId: username.toLowerCase(),
                        displayName: username,
                      );
                    }
                  },
                  child: const Text('Chat'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Opens (or creates) a DM room and navigates to it.
  /// Also saves the contact to Hive for future searches.
  Future<void> _startChat({
    required String contactExternalId,
    required String displayName,
  }) async {
    final chatService = context.read<ChatService>();
    final myId = chatService.client.config.userId;

    // Prevent chatting with yourself
    if (contactExternalId == myId) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("That's you! Enter someone else's username."),
          ),
        );
      }
      return;
    }

    // Deterministic room ID so both sides always resolve the same room
    final parts = [myId, contactExternalId]..sort();
    final roomExternalId = parts.join('-');

    try {
      final room = await chatService.getOrCreateRoom(
        contactExternalId: contactExternalId,
        contactDisplayName: displayName,
        roomExternalId: roomExternalId,
      );

      // Save this contact to Hive so they appear in future searches
      await Contact.save(Contact(id: contactExternalId, name: displayName));

      if (mounted) {
        Navigator.of(context)
            .push(
              MaterialPageRoute(
                builder: (_) =>
                    CustomChatScreen(room: room, chatName: displayName),
              ),
            )
            .then((_) => _loadRooms());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open chat: $e')));
      }
    }
  }
}
