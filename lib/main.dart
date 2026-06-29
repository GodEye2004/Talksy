import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rivium_chat_ui/rivium_chat_ui.dart';
import 'services/chat_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'package:rivium_push/rivium_push.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  final riviumKey = dotenv.env['RIVIUM_API_KEY'];

  // Correctly passing the config object
  await RiviumPush.init(
    RiviumPushConfig(
      apiKey: riviumKey.toString(),
      showServiceNotification: true,
      showNotificationInForeground: true,
      notificationIcon: 'ic_notification',
      usePushKit: false,
      autoConnect: true,
    ),
  );
  await RiviumPush.register();
  // Initialize Hive
  await Hive.initFlutter();
  final userBox = await Hive.openBox('user_box');

  final String? savedUuid = userBox.get('uuid');
  final String? savedUsername = userBox.get('username');
  final bool isLoggedIn = savedUuid != null && savedUsername != null;

  await Hive.openBox('contacts_box');

  runApp(
    MyApp(
      isLoggedIn: isLoggedIn,
      initialUuid: savedUuid,
      initialUsername: savedUsername,
    ),
  );
}

class MyApp extends StatefulWidget {
  final bool isLoggedIn;
  final String? initialUuid;
  final String? initialUsername;

  const MyApp({
    Key? key,
    required this.isLoggedIn,
    this.initialUuid,
    this.initialUsername,
  }) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final ChatService _chatService = ChatService();
  bool _isInit = false;

  @override
  void initState() {
    super.initState();
    if (widget.isLoggedIn) {
      _initChatService();
    }
  }

  Future<void> _initChatService() async {
    try {
      await _chatService.init(widget.initialUuid!, widget.initialUsername!);
      setState(() {
        _isInit = true;
      });
    } catch (e) {
      print('Failed to auto-login to ChatService: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _chatService,
      child: MaterialApp(
        title: 'Rivium Chat',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        builder: (context, child) {
          final chatService = context.watch<ChatService>();
          if (chatService.hasClient) {
            return RiviumChatProvider(
              client: chatService.client,
              child: child!,
            );
          }
          return child!;
        },
        home: widget.isLoggedIn
            ? (_isInit
                  ? HomeScreen()
                  : const Scaffold(
                      body: Center(child: CircularProgressIndicator()),
                    ))
            : LoginScreen(),
      ),
    );
  }
}
