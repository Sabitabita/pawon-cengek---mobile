import 'dart:async';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class KameraLokasiView extends StatefulWidget {
  final String namaKaryawan;

  const KameraLokasiView({
    super.key,
    this.namaKaryawan = 'Kasir Pawon Cengek',
  });

  @override
  State<KameraLokasiView> createState() => _KameraLokasiViewState();
}

class _KameraLokasiViewState extends State<KameraLokasiView> {
  final String _viewType =
      'webcam-view-${DateTime.now().millisecondsSinceEpoch}';
  html.VideoElement? _videoElement;
  html.MediaStream? _mediaStream;

  Uint8List? _fotoBytes;
  String? _koordinatLokasi;
  String? _waktuJepret;
  String _jenisAbsen = 'Clock In (Masuk Shift)';
  bool _kameraSiap = false;
  bool _isLoading = false;
  String? _errorKamera;

  final _riwayatAbsensi = [];

  @override
  void initState() {
    super.initState();
    _inisialisasiWebcam();
  }

  Future<void> _inisialisasiWebcam() async {
    try {
      final video = html.VideoElement()
        ..autoplay = true
        ..muted = true
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'cover'
        ..style.transform = 'scaleX(-1)'; // Efek cermin selfie

      // Daftarkan elemen video ke Flutter Web
      ui_web.platformViewRegistry.registerViewFactory(
        _viewType,
        (int viewId) => video,
      );

      final stream = await html.window.navigator.mediaDevices!.getUserMedia({
        'video': {'facingMode': 'user'},
        'audio': false,
      });

      video.srcObject = stream;
      await video.play();

      if (!mounted) return;
      setState(() {
        _videoElement = video;
        _mediaStream = stream;
        _kameraSiap = true;
        _errorKamera = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorKamera = 'Tidak dapat mengakses kamera browser: $e';
      });
    }
  }

  Future<void> _jepretDariKamera() async {
    if (_videoElement == null || !_kameraSiap) return;
    setState(() => _isLoading = true);

    try {
      // 1. Tangkap frame langsung dari video webcam ke Canvas
      final width = _videoElement!.videoWidth > 0
          ? _videoElement!.videoWidth
          : 640;
      final height = _videoElement!.videoHeight > 0
          ? _videoElement!.videoHeight
          : 480;

      final canvas = html.CanvasElement(width: width, height: height);
      final ctx = canvas.context2D;
      // Balik horizontal agar hasil jepretan sama seperti preview selfie
      ctx.translate(width, 0);
      ctx.scale(-1, 1);
      ctx.drawImageScaled(_videoElement!, 0, 0, width, height);

      final blob = await canvas.toBlob('image/jpeg', 0.85);
      final reader = html.FileReader();
      final completer = Completer<Uint8List>();
      reader.readAsArrayBuffer(blob);
      reader.onLoadEnd.listen((_) {
        completer.complete(reader.result as Uint8List);
      });
      final bytes = await completer.future;

      // 2. Ambil koordinat GPS secara bersamaan
      String infoLokasi = 'Izin lokasi belum diaktifkan';
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        final posisi = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );
        infoLokasi =
            'Lat: ${posisi.latitude.toStringAsFixed(6)}, Long: ${posisi.longitude.toStringAsFixed(6)}';
      }

      final now = DateTime.now();
      final waktuFormat =
          '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} '
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')} WIB';

      if (!mounted) return;
      setState(() {
        _fotoBytes = bytes;
        _koordinatLokasi = infoLokasi;
        _waktuJepret = waktuFormat;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil gambar/GPS: $e')),
      );
    }
  }

  void _simpanAbsensi() {
    if (_fotoBytes == null) return;

    setState(() {
      _riwayatAbsensi.insert(0, {
        'nama': widget.namaKaryawan,
        'jenis': _jenisAbsen,
        'lokasi': _koordinatLokasi ?? '-',
        'waktu': _waktuJepret ?? '-',
        'foto': _fotoBytes!,
      });
      _fotoBytes = null;
      _koordinatLokasi = null;
      _waktuJepret = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$_jenisAbsen tercatat beserta lokasi GPS!'),
        backgroundColor: Colors.green.shade700,
      ),
    );
  }

  @override
  void dispose() {
    // Matikan lampu kamera saat keluar dari halaman
    _mediaStream?.getTracks().forEach((track) => track.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Absensi Kamera & GPS'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Colors.orange.shade50,
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.deepOrange,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                title: Text(
                  widget.namaKaryawan,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('Outlet: Warung Makan Pawon Cengek'),
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: _jenisAbsen,
              decoration: const InputDecoration(
                labelText: 'Jenis Kehadiran',
                border: OutlineInputBorder(),
                prefixIcon:
                    Icon(Icons.access_time_filled, color: Colors.deepOrange),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Clock In (Masuk Shift)',
                  child: Text('Clock In (Masuk Shift)'),
                ),
                DropdownMenuItem(
                  value: 'Clock Out (Pulang Shift)',
                  child: Text('Clock Out (Pulang Shift)'),
                ),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _jenisAbsen = val);
              },
            ),
            const SizedBox(height: 14),

            // Kotak Live Camera / Hasil Jepretan + Watermark GPS
            Container(
              height: 320,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.deepOrange, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: _fotoBytes != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(_fotoBytes!, fit: BoxFit.cover),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.9),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.deepOrange,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    _jenisAbsen,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on,
                                      color: Colors.redAccent,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        _koordinatLokasi ?? '-',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  'Waktu: $_waktuJepret',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : _errorKamera != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              _errorKamera!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        )
                      : !_kameraSiap
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Colors.deepOrange,
                              ),
                            )
                          : Stack(
                              fit: StackFit.expand,
                              children: [
                                HtmlElementView(viewType: _viewType),
                                Positioned(
                                  top: 10,
                                  left: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.fiber_manual_record,
                                          color: Colors.white,
                                          size: 12,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'LIVE KAMERA',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
            ),
            const SizedBox(height: 14),

            // Tombol Jepret & Simpan
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _fotoBytes == null ? Icons.camera : Icons.refresh,
                          ),
                    label: Text(
                      _fotoBytes == null ? 'Jepret Kamera' : 'Foto Ulang',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrange,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: _isLoading
                        ? null
                        : () {
                            if (_fotoBytes != null) {
                              setState(() => _fotoBytes = null);
                            } else {
                              _jepretDariKamera();
                            }
                          },
                  ),
                ),
                if (_fotoBytes != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Simpan Absensi'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: _simpanAbsensi,
                    ),
                  ),
                ],
              ],
            ),

            // Daftar Riwayat Absensi
            if (_riwayatAbsensi.isNotEmpty) ...[
              const Divider(height: 32),
              const Text(
                'Riwayat Absensi Hari Ini',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ..._riwayatAbsensi.map(
                (item) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        item['foto'],
                        width: 54,
                        height: 54,
                        fit: BoxFit.cover,
                      ),
                    ),
                    title: Text(
                      item['jenis'],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${item['lokasi']}\n${item['waktu']}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    isThreeLine: true,
                    trailing: const Icon(
                      Icons.verified,
                      color: Colors.green,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}