import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const SoulLinkApp());
}

class SoulLinkApp extends StatelessWidget {
  const SoulLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SoulLink',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF9A8B),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const ChatScreen(),
    );
  }
}

class ChatMessage {
  final bool isUser;
  final String content;
  final DateTime time;

  ChatMessage({required this.isUser, required this.content, required this.time});
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<ChatMessage> _messages = [];
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  WebSocketChannel? _channel;
  String _serverUrl = 'ws://localhost:8080';
  bool _isConnected = false;
  bool _isSending = false;
  bool _showSettings = false;

  String _apiKey = '';
  String _baseUrl = 'https://api.deepseek.com';
  String _model = 'deepseek-chat';
  String _systemPrompt = '';

  @override
  void initState() {
    super.initState();
    _loadConfig();
    _connect();
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _apiKey = prefs.getString('api_key') ?? '';
      _baseUrl = prefs.getString('base_url') ?? 'https://api.deepseek.com';
      _model = prefs.getString('model') ?? 'deepseek-chat';
      _systemPrompt = prefs.getString('system_prompt') ?? '';
    });
  }

  Future<void> _saveConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_key', _apiKey);
    await prefs.setString('base_url', _baseUrl);
    await prefs.setString('model', _model);
    await prefs.setString('system_prompt', _systemPrompt);
  }

  Future<void> _connect() async {
    try {
      _channel = WebSocketChannel.connect(Uri.parse('$_serverUrl/ws/chat'));
      setState(() => _isConnected = true);
      _channel!.stream.listen(
        (message) {
          final data = jsonDecode(message as String);
          if (data['type'] == 'text_delta') {
            setState(() {
              if (_messages.isNotEmpty && !_messages.last.isUser) {
                _messages.last = ChatMessage(
                  isUser: false,
                  content: _messages.last.content + data['content'],
                  time: _messages.last.time,
                );
              } else {
                _messages.add(ChatMessage(
                  isUser: false,
                  content: data['content'],
                  time: DateTime.now(),
                ));
              }
            });
            _scrollToBottom();
          } else if (data['type'] == 'done') {
            setState(() => _isSending = false);
          } else if (data['type'] == 'error') {
            setState(() {
              _isSending = false;
              _messages.add(ChatMessage(
                isUser: false,
                content: '[错误] ${data['content']}',
                time: DateTime.now(),
              ));
            });
            _scrollToBottom();
          }
        },
        onDone: () {
          setState(() => _isConnected = false);
        },
        onError: (_) {
          setState(() => _isConnected = false);
        },
      );
    } catch (_) {
      setState(() => _isConnected = false);
    }
  }

  Future<void> _saveSettings() async {
    if (_apiKey.isNotEmpty) {
      try {
        final response = await http.post(
          Uri.parse('http://localhost:8080/api/config'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'api_key': _apiKey,
            'base_url': _baseUrl,
            'model': _model,
            if (_systemPrompt.isNotEmpty) 'system_prompt': _systemPrompt,
          }),
        );
        if (response.statusCode == 200) {
          await _saveConfig();
          if (!_isConnected) await _connect();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('设置已保存')),
            );
          }
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('保存失败，请确认后端服务已启动')),
          );
        }
      }
    }
  }

  void _sendMessage() {
    final text = _inputController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() {
      _messages.add(ChatMessage(isUser: true, content: text, time: DateTime.now()));
      _isSending = true;
    });
    _inputController.clear();
    _scrollToBottom();

    _channel?.sink.add(jsonEncode({'message': text}));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SoulLink'),
        centerTitle: true,
        actions: [
          Icon(_isConnected ? Icons.wifi : Icons.wifi_off,
              color: _isConnected ? Colors.green : Colors.red),
          const SizedBox(width: 16),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => setState(() => _showSettings = !_showSettings),
          ),
        ],
      ),
      body: _showSettings ? _buildSettingsPanel() : _buildChatPanel(),
    );
  }

  Widget _buildChatPanel() {
    return Column(
      children: [
        Expanded(child: _buildMessageList()),
        _buildInputBar(),
      ],
    );
  }

  Widget _buildMessageList() {
    if (_messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite, size: 64, color: Colors.pink.shade200),
            const SizedBox(height: 16),
            Text(
              'SoulLink',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              _isConnected ? '你好呀~ 有什么想聊的吗？' : '正在连接后端服务...',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        return _buildMessageBubble(_messages[index]);
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    final isLast = msg == _messages.last;
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        decoration: BoxDecoration(
          color: msg.isUser
              ? Theme.of(context).colorScheme.primary
              : Colors.grey.shade100,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(msg.isUser ? 16 : 4),
            bottomRight: Radius.circular(msg.isUser ? 4 : 16),
          ),
        ),
        child: Text(
          msg.content + (isLast && _isSending && !msg.isUser ? '▊' : ''),
          style: TextStyle(
            color: msg.isUser ? Colors.white : Colors.black87,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _inputController,
                decoration: InputDecoration(
                  hintText: '输入消息...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onSubmitted: (_) => _sendMessage(),
                enabled: !_isSending,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _isSending ? null : _sendMessage,
              icon: _isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsPanel() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          Text('设置', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 20),
          TextField(
            decoration: const InputDecoration(
              labelText: 'DeepSeek API Key',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.key),
            ),
            obscureText: true,
            controller: TextEditingController(text: _apiKey),
            onChanged: (v) => _apiKey = v,
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: 'API 地址',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.link),
            ),
            controller: TextEditingController(text: _baseUrl),
            onChanged: (v) => _baseUrl = v,
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: '模型名称',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.smart_toy),
            ),
            controller: TextEditingController(text: _model),
            onChanged: (v) => _model = v,
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: '系统提示词（可选）',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.description),
            ),
            controller: TextEditingController(text: _systemPrompt),
            onChanged: (v) => _systemPrompt = v,
            maxLines: 5,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saveSettings,
            child: const Text('保存设置'),
          ),
          const SizedBox(height: 16),
          Text(
            '提示：请确保后端服务已启动\n在 backend 目录运行: python server.py',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
