import 'dart:async';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../auth/auth_service.dart';

enum _Conn { connecting, live, disconnected }

class LiveScreen extends StatefulWidget {
  const LiveScreen({super.key});

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> {
  // 10.0.2.2 is how the Android emulator reaches your laptop's localhost.
  static const _url = 'ws://10.0.2.2:8081/echo';
  static const _maxMessages = 50;

  final _input = TextEditingController();
  final _messages = <String>[];

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _retry;
  int _gen = 0; // identifies the current connection attempt
  _Conn _conn = _Conn.connecting;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  void _teardown() {
    _sub?.cancel(); // cancel the listener before closing the sink
    _sub = null;
    _channel?.sink.close();
    _channel = null;
  }

  Future<void> _connect() async {
    if (!mounted) return;
    _retry?.cancel();
    _teardown();
    final gen = ++_gen;
    if (_conn != _Conn.connecting) {
      setState(() => _conn = _Conn.connecting);
    }

    try {
      final channel = IOWebSocketChannel.connect(
        Uri.parse(_url),
        pingInterval: const Duration(seconds: 5), // detects a dead link
      );
      _channel = channel;
      await channel.ready; // connect() never throws, ready does
      if (!mounted || gen != _gen) {
        channel.sink.close();
        return;
      }
      setState(() => _conn = _Conn.live);
      _sub = channel.stream.listen(
        (data) {
          if (!mounted || gen != _gen) return;
          setState(() {
            _messages.add('$data');
            if (_messages.length > _maxMessages) _messages.removeAt(0);
          });
        },
        onError: (_) => _onLost(gen),
        onDone: () => _onLost(gen),
      );
    } catch (_) {
      _onLost(gen);
    }
  }

  void _onLost(int gen) {
    if (!mounted || gen != _gen) return; // an older attempt, ignore
    _teardown();
    setState(() => _conn = _Conn.disconnected);
    _retry?.cancel();
    _retry = Timer(const Duration(seconds: 3), _connect);
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty || _conn != _Conn.live) return;
    _channel?.sink.add(text);
    _input.clear();
  }

  @override
  void dispose() {
    _gen++; // invalidate any pending callbacks
    _retry?.cancel();
    _sub?.cancel();
    _channel?.sink.close();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (_conn) {
      _Conn.connecting => ('Connecting...', Colors.orange),
      _Conn.live => ('Live', Colors.green),
      _Conn.disconnected => ('Disconnected, retrying...', Colors.red),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => AuthService().signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: color,
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? const Center(child: Text('Waiting...'))
                : ListView.builder(
                    itemCount: _messages.length,
                    itemBuilder: (context, i) => ListTile(
                      dense: true,
                      title: Text(_messages[i]),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      labelText: 'Message',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _conn == _Conn.live ? _send : null,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}