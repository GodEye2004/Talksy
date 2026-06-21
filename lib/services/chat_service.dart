import 'package:rivium_chat/rivium_chat.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ChatService extends ChangeNotifier {
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  RiviumChatClient? _client;
  bool _isConnected = false;

  RiviumChatClient get client {
    if (_client == null) throw Exception('Client not initialized');
    return _client!;
  }

  bool get isConnected => _isConnected;
  bool get hasClient => _client != null;

  // Initialize client with user credentials
  Future<void> init(String userId, String displayName) async {
    final baseUrl = dotenv.env['RIVIUM_API_KEY'];

    if (_client != null) {
      _client!.dispose();
    }

    final config = RiviumChatConfig(
      apiKey: baseUrl.toString(),
      userId: userId,
      userInfo: {'displayName': displayName},
    );

    _client = RiviumChatClient(config);
    await _client!.connect();
    _isConnected = true;
    notifyListeners();

    // Listen to connection state changes globally
    _client!.onConnectionStateChange.listen((state) {
      _isConnected = state == ConnectionState.connected;
      notifyListeners();
    });
  }

  // Find or create a direct room with a contact
  Future<Room> getOrCreateRoom({
    required String contactExternalId,
    required String contactDisplayName,
    required String roomExternalId, // e.g., 'user1-user2'
  }) async {
    final room = await client.findOrCreateRoom(
      externalId: roomExternalId,
      type: RoomType.direct,
      participants: [
        {
          'externalUserId': client.config.userId,
          'displayName': client.config.userInfo?['displayName'] ?? 'Me',
        },
        {
          'externalUserId': contactExternalId,
          'displayName': contactDisplayName,
        },
      ],
    );
    return room;
  }

  // Find or create a group room
  Future<Room> createGroupRoom({
    required String groupName,
    required List<Map<String, String>> participants,
  }) async {
    // add self
    final allParticipants = [
      {
        'externalUserId': client.config.userId,
        'displayName': client.config.userInfo?['displayName'] ?? 'Me',
      },
      ...participants
    ];
    final room = await client.findOrCreateRoom(
      externalId: groupName.toLowerCase().replaceAll(' ', '-'),
      type: RoomType.group,
      metadata: {'name': groupName},
      participants: allParticipants,
    );
    return room;
  }

  // Send a message
  Future<void> sendMessage(String roomId, String content) async {
    await client.sendMessage(roomId, content: content);
  }

  // Disconnect cleanly instead of disposing the entire ChangeNotifier
  void disconnect() {
    _client?.dispose();
    _client = null;
    _isConnected = false;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!kReleaseMode) {
      super.notifyListeners();
    }
  }
}
