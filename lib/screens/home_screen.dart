import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rivium_chat/rivium_chat.dart';
import 'package:talksy/models/contact.dart';
import 'package:talksy/screens/chat_screen.dart';
import 'package:talksy/screens/rooms/rooms.dart';
import 'package:talksy/screens/users/users.dart';
import 'package:talksy/services/chat_service.dart';
import 'package:rivium_push/rivium_push.dart';
import 'package:talksy/widgets/navigation_btn.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Room>> _roomsFuture;
  // late Future<List<Contact>> _usersFuture;
  Contact? currentUser;
  int _currentNavIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadRooms();
    _setupPushNotifications();
  }

  void _setupPushNotifications() {
    RiviumPush.onMessage((message) {
      print('Title: ${message.title}');
      print('Body: ${message.body}');
    });

    RiviumPush.onConnectionState((connected) {
      print(connected ? 'Rivium Push Connected' : 'Rivium Push Disconnected');
    });

    // 3. Safely check for BOTH null and empty strings
    final String pushId =
        (currentUser?.id != null && currentUser!.id.isNotEmpty)
        ? currentUser!.id
        : 'anonymous_user';

    RiviumPush.register(userId: pushId);
  }

  void _loadRooms() {
    final chatService = context.read<ChatService>();
    setState(() {
      _roomsFuture = chatService.client.listRooms();
    });
  }

  // Tab pages — swap these for your real screens
  static const _pages = [Rooms(), _ContactsTab(), _CallsTab(), _SettingsTab()];

  static const _titles = ['Chats', 'Contacts', 'Calls', 'Settings'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Image.asset(
            'assets/logo.png',
            width: 28,
            height: 28,
            // Fallback if asset missing during development:
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.send, color: Colors.white, size: 22),
          ),
        ),
        title: Text(
          _titles[_currentNavIndex],
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: _showSearchUserDialog,
          ),
          if (_currentNavIndex == 0)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () {}, // compose new chat
            ),
        ],
      ),
      body: IndexedStack(index: _currentNavIndex, children: _pages),
      bottomNavigationBar: TelegramNavBar(
        currentIndex: _currentNavIndex,
        onTap: (i) => setState(() => _currentNavIndex = i),
      ),
      floatingActionButton: _currentNavIndex == 0
          ? FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const Users()),
                );
              }, // compose new chat
              child: const Icon(Icons.person_add_alt_1_outlined),
            )
          : null,
    );
  }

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

class _ContactsTab extends StatelessWidget {
  const _ContactsTab();
  @override
  Widget build(BuildContext context) => const Center(
    child: Text('Contacts', style: TextStyle(color: Colors.grey)),
  );
}

class _CallsTab extends StatelessWidget {
  const _CallsTab();
  @override
  Widget build(BuildContext context) => const Center(
    child: Text('Calls', style: TextStyle(color: Colors.grey)),
  );
}

class _SettingsTab extends StatelessWidget {
  const _SettingsTab();
  @override
  Widget build(BuildContext context) => const Center(
    child: Text('Settings', style: TextStyle(color: Colors.grey)),
  );
}
