import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';

class UdpSender {
  static const host = '192.168.4.1';
  static const port = 8888;
  static const _interval = Duration(milliseconds: 10);

  /// ASCII "RC", big-endian
  static const _magic = [0x52, 0x43];

  /// magic (2) + throttle (1) + steering (1)
  static const _packetSize = 4;

  static const _min = -100;
  static const _max = 100;

  static final _address = InternetAddress(host);

  RawDatagramSocket? _socket;
  Timer? _timer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  /// Incremented on each rebind/dispose: the result of a stale
  /// asynchronous bind is discarded to prevent two sockets from existing simultaneously.
  int _bindGeneration = 0;
  bool _started = false;

  int throttle = 0;
  int steering = 0;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    // Any event (Wi-Fi up/down, network change, none -> Wi-Fi, etc.)
    // triggers the recreation of the socket. No filtering based on
    // the result is needed — we respond to everything.
    _connectivitySub = Connectivity().onConnectivityChanged.listen((_) {
      _rebind();
    });

    await _rebind();

    _timer = Timer.periodic(_interval, (_) {
      final socket = _socket;
      if (socket == null) return;
      final data = Int8List(_packetSize)
        ..[0] = _magic[0]
        ..[1] = _magic[1]
        ..[2] = throttle.clamp(_min, _max)
        ..[3] = steering.clamp(_min, _max);
      try {
        socket.send(data, _address, port);
      } on SocketException {
        // The route might have been lost before the event —
        // the socket will be recreated via onConnectivityChanged;
        // we don't do anything here
      }
    });
  }

  Future<void> _rebind() async {
    final generation = ++_bindGeneration;
    _socket?.close();
    _socket = null;

    final RawDatagramSocket socket;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    } on SocketException {
      return;
    }

    // While the binding process was underway, a new event arrived
    // or a dispose occurred — this socket is no longer needed.
    if (!_started || generation != _bindGeneration) {
      socket.close();
      return;
    }

    // Draining incoming datagrams (otherwise they accumulate in the buffer) + self-heal.
    socket.listen((event) {
      if (event == RawSocketEvent.read) {
        while (socket.receive() != null) {}
      }
    }, onError: (_) => _rebind());

    _socket = socket;
  }

  void dispose() {
    _started = false;
    _bindGeneration++;
    _connectivitySub?.cancel();
    _connectivitySub = null;
    _timer?.cancel();
    _timer = null;
    _socket?.close();
    _socket = null;
  }
}
