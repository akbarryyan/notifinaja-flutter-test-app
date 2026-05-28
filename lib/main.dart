import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:notifinaja_sdk/notifinaja_sdk.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Ignore in background bootstrap. The foreground UI shows a clearer message.
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  FirebaseBootstrapResult bootstrapResult;

  try {
    await Firebase.initializeApp();
    bootstrapResult = const FirebaseBootstrapResult();
  } catch (error) {
    bootstrapResult = FirebaseBootstrapResult(
      errorMessage:
          'Firebase belum terkonfigurasi penuh. Tambahkan file konfigurasi '
          'Firebase (Android: google-services.json, iOS: GoogleService-Info.plist) '
          'atau jalankan flutterfire configure. Detail: $error',
    );
  }

  runApp(NotifinajaTestApp(bootstrapResult: bootstrapResult));
}

class NotifinajaTestApp extends StatelessWidget {
  const NotifinajaTestApp({super.key, required this.bootstrapResult});

  final FirebaseBootstrapResult bootstrapResult;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notifinaja Test App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFBF5B04),
          brightness: Brightness.light,
        ),
      ),
      home: NotifinajaDemoPage(bootstrapResult: bootstrapResult),
    );
  }
}

class NotifinajaDemoPage extends StatefulWidget {
  const NotifinajaDemoPage({super.key, required this.bootstrapResult});

  final FirebaseBootstrapResult bootstrapResult;

  @override
  State<NotifinajaDemoPage> createState() => _NotifinajaDemoPageState();
}

class _NotifinajaDemoPageState extends State<NotifinajaDemoPage> {
  final _apiKeyController = TextEditingController(
    text: 'pc_540d3b7b724cc28244dec8d2d1caf2984466',
  );
  final _baseUrlController = TextEditingController(
    text: 'http://172.20.10.3:3000',
  );
  final _userIdController = TextEditingController(text: 'user_flutter_demo');
  final _appVersionController = TextEditingController(text: '1.0.0');
  final _deviceModelController = TextEditingController(
    text: 'Android Emulator',
  );

  bool _isSubmitting = false;
  String? _statusMessage;
  String? _responsePreview;
  String? _latestFcmToken;
  String? _openedTrackingMessage;

  bool get _firebaseReady => widget.bootstrapResult.errorMessage == null;

  @override
  void initState() {
    super.initState();
    _setupNotificationOpenTracking();
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _baseUrlController.dispose();
    _userIdController.dispose();
    _appVersionController.dispose();
    _deviceModelController.dispose();
    super.dispose();
  }

  Future<void> _setupNotificationOpenTracking() async {
    if (!_firebaseReady) {
      return;
    }

    try {
      FirebaseMessaging.onMessageOpenedApp.listen(_handleOpenedRemoteMessage);

      final initialMessage = await FirebaseMessaging.instance
          .getInitialMessage();

      if (initialMessage != null) {
        await _handleOpenedRemoteMessage(initialMessage);
      }
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _openedTrackingMessage =
            'Listener open tracking belum aktif di environment ini. Saat app dijalankan di device nyata dengan Firebase siap, event open akan otomatis dicatat.';
      });
    }
  }

  Future<void> _handleOpenedRemoteMessage(RemoteMessage message) async {
    final notificationId = message.data['notificationId'];

    if (notificationId is! String || notificationId.trim().isEmpty) {
      if (!mounted) {
        return;
      }

      setState(() {
        _openedTrackingMessage =
            'Notifikasi dibuka, tapi payload tidak membawa notificationId sehingga event open tidak dikirim.';
      });
      return;
    }

    try {
      final fcmToken = await _fcmTokenProvider();
      final result = await Notifinaja.trackNotificationOpened(
        notificationId: notificationId,
        fcmToken: fcmToken,
        apiKey: _apiKeyController.text.trim(),
        baseUrl: _baseUrlController.text.trim(),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _openedTrackingMessage =
            'Open tracked untuk ${result.notificationId} pada ${result.openedAt.toIso8601String()}'
            '${result.alreadyTracked ? ' (sudah tercatat sebelumnya).' : '.'}';
      });
    } on NotifinajaException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _openedTrackingMessage = 'Open tracking gagal: ${error.message}';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _openedTrackingMessage = 'Open tracking gagal: $error';
      });
    }
  }

  Future<void> _registerDevice() async {
    setState(() {
      _isSubmitting = true;
      _statusMessage = null;
      _responsePreview = null;
    });

    try {
      final result = await Notifinaja.init(
        apiKey: _apiKeyController.text.trim(),
        baseUrl: _baseUrlController.text.trim(),
        platform: DevicePlatform.android,
        userId: _userIdController.text.trim(),
        appVersion: _appVersionController.text.trim(),
        deviceModel: _deviceModelController.text.trim(),
        getFcmToken: _fcmTokenProvider,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _statusMessage = 'Registrasi berhasil.';
        _latestFcmToken = result.device.fcmToken;
        _responsePreview =
            '''
Project: ${result.project.name}
Device ID: ${result.device.id}
Token: ${result.device.fcmToken}
Platform: ${result.device.platform}
Last active: ${result.device.lastActiveAt}
''';
      });
    } on NotifinajaException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _statusMessage = 'Registrasi gagal.';
        _responsePreview = error.toString();
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _statusMessage = 'Terjadi error tak terduga.';
        _responsePreview = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<String?> _fcmTokenProvider() async {
    if (!_firebaseReady) {
      throw NotifinajaException(widget.bootstrapResult.errorMessage!);
    }

    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      throw const NotifinajaException(
        'Izin notifikasi ditolak. Izinkan notifikasi agar FCM token bisa dibuat.',
      );
    }

    final token = await messaging.getToken();

    if (token == null || token.trim().isEmpty) {
      throw const NotifinajaException(
        'FCM token tidak tersedia. Pastikan konfigurasi Firebase project dan device sudah benar.',
      );
    }

    return token;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F1E7),
      appBar: AppBar(
        title: const Text('Notifinaja Test App'),
        backgroundColor: const Color(0xFFF6F1E7),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color.fromRGBO(72, 52, 24, 0.08),
                    blurRadius: 28,
                    offset: Offset(0, 16),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_firebaseReady) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 18),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1DF),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFF0C48B)),
                      ),
                      child: Text(
                        widget.bootstrapResult.errorMessage!,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Color(0xFF7A4509),
                        ),
                      ),
                    ),
                  ],
                  if (_openedTrackingMessage != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 18),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF7EC),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFB8E0C0)),
                      ),
                      child: Text(
                        _openedTrackingMessage!,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Color(0xFF1E5A2B),
                        ),
                      ),
                    ),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE2C2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'SDK Demo',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Uji integrasi notifinaja_sdk ke backend lokal dengan token FCM asli.',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Gunakan base URL lokal dan API key project dari dashboard web. Saat tombol ditekan, app akan request permission notifikasi lalu mengambil token FCM sungguhan.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF5F5A52),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _InputField(
                    controller: _baseUrlController,
                    label: 'Base URL',
                    hintText: 'http://10.0.2.2:3000',
                    helperText:
                        'Android fisik via Wi-Fi: pakai IP LAN komputer Anda',
                  ),
                  const SizedBox(height: 16),
                  _InputField(
                    controller: _apiKeyController,
                    label: 'API Key',
                    hintText: 'pc_xxx',
                  ),
                  const SizedBox(height: 16),
                  _InputField(
                    controller: _userIdController,
                    label: 'User ID',
                    hintText: 'user_123',
                  ),
                  const SizedBox(height: 16),
                  _InputField(
                    controller: _appVersionController,
                    label: 'App Version',
                    hintText: '1.0.0',
                  ),
                  const SizedBox(height: 16),
                  _InputField(
                    controller: _deviceModelController,
                    label: 'Device Model',
                    hintText: 'Android Emulator',
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isSubmitting ? null : _registerDevice,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFBF5B04),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        _isSubmitting
                            ? 'Mengirim...'
                            : 'Register Device via FCM + SDK',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1A17),
                borderRadius: BorderRadius.circular(24),
              ),
              child: DefaultTextStyle(
                style: const TextStyle(
                  color: Color(0xFFF5EEE4),
                  fontSize: 13,
                  height: 1.6,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Catatan cepat',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      '- Android fisik via Wi-Fi gunakan IP LAN komputer Anda, misalnya http://192.168.18.134:3000.',
                    ),
                    const Text(
                      '- Android emulator pakai http://10.0.2.2:3000, sedangkan iOS simulator biasanya bisa langsung pakai http://127.0.0.1:3000.',
                    ),
                    const Text(
                      '- Sebelum token FCM bisa keluar, project ini harus terhubung ke Firebase yang benar.',
                    ),
                    const Text(
                      '- Ikuti docs resmi FlutterFire: flutterfire configure atau pasang file konfigurasi platform secara manual.',
                    ),
                    if (_latestFcmToken != null) ...[
                      const SizedBox(height: 18),
                      const Text(
                        'FCM token terakhir',
                        style: TextStyle(
                          color: Color(0xFFFFD29A),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        _latestFcmToken!,
                        style: const TextStyle(
                          color: Color(0xFFE8DCCA),
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    ],
                    if (_statusMessage != null) ...[
                      const SizedBox(height: 18),
                      Text(
                        _statusMessage!,
                        style: const TextStyle(
                          color: Color(0xFFFFD29A),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    if (_responsePreview != null) ...[
                      const SizedBox(height: 10),
                      SelectableText(
                        _responsePreview!,
                        style: const TextStyle(
                          color: Color(0xFFE8DCCA),
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FirebaseBootstrapResult {
  const FirebaseBootstrapResult({this.errorMessage});

  final String? errorMessage;
}

class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.label,
    required this.hintText,
    this.helperText,
  });

  final TextEditingController controller;
  final String label;
  final String hintText;
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hintText,
            helperText: helperText,
            filled: true,
            fillColor: const Color(0xFFF7F4EF),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}
