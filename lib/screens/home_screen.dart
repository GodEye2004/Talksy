import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rivium_chat/rivium_chat.dart' hide ConnectionState;
import 'package:rivium_chat_ui/rivium_chat_ui.dart';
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

    // Refresh rooms list when a new message arrives
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chatService = context.read<ChatService>();
      chatService.client.onMessage.listen((_) {
        if (mounted) {
          _loadRooms();
        }
      });
    });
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
      body: chatService.isConnected
          ? FutureBuilder<List<Room>>(
              future: _roomsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final rooms = snapshot.data ?? [];
                if (rooms.isEmpty) {
                  return const Center(
                    child: Text(
                      'No chats yet. Tap the search icon to find someone!',
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => _loadRooms(),
                  child: ListView.builder(
                    itemCount: rooms.length,
                    itemBuilder: (ctx, index) {
                      final room = rooms[index];
                      // Find chat name
                      String chatName = room.name ?? 'Chat';
                      if (room.type == RoomType.direct) {
                        final myId = chatService.client.config.userId;
                        try {
                          final other = room.participants.firstWhere(
                            (p) => p.externalUserId != myId,
                          );
                          chatName = other.displayName ?? other.externalUserId;
                        } catch (_) {}
                      }

                      return ChatRoomListTile(
                        room: room,
                        currentUserId: chatService.client.config.userId,
                        // Unread count and last message would ideally come from the room model
                        // if the SDK supports it. If not, they are optional.
                        onTap: () {
                          Navigator.of(context)
                              .push(
                                MaterialPageRoute(
                                  builder: (_) => CustomChatScreen(
                                    room: room,
                                    chatName: chatName,
                                  ),
                                ),
                              )
                              .then((_) => _loadRooms()); // refresh on back
                        },
                      );
                    },
                  ),
                );
              },
            )
          : const Center(child: CircularProgressIndicator()),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateGroupDialog,
        child: const Icon(Icons.group_add),
      ),
    );
  }

  void _showSearchUserDialog() {
    final _usernameController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('New Chat'),
          content: TextField(
            controller: _usernameController,
            decoration: const InputDecoration(hintText: 'Enter exact username'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final username = _usernameController.text.trim();
                if (username.isNotEmpty) {
                  final chatService = context.read<ChatService>();
                  Navigator.pop(dialogContext);

                  final contactExternalId = username.toLowerCase();
                  final myId = chatService.client.config.userId;
                  final roomExternalId = [myId, contactExternalId]..sort();

                  final room = await chatService.getOrCreateRoom(
                    contactExternalId: contactExternalId,
                    contactDisplayName: username,
                    roomExternalId: roomExternalId.join('-'),
                  );

                  if (mounted) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            CustomChatScreen(room: room, chatName: username),
                      ),
                    );
                  }
                }
              },
              child: const Text('Chat'),
            ),
          ],
        );
      },
    );
  }

  void _showCreateGroupDialog() {
    final _groupNameController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Create Group'),
          content: TextField(
            controller: _groupNameController,
            decoration: const InputDecoration(hintText: 'Group Name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = _groupNameController.text.trim();
                if (name.isNotEmpty) {
                  final chatService = context.read<ChatService>();
                  Navigator.pop(dialogContext);
                  final room = await chatService.createGroupRoom(
                    groupName: name,
                    participants: [
                      {'externalUserId': 'user_alice', 'displayName': 'Alice'},
                      {'externalUserId': 'user_bob', 'displayName': 'Bob'},
                    ],
                  );
                  if (mounted) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            CustomChatScreen(room: room, chatName: name),
                      ),
                    );
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }
}
