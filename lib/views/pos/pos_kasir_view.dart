import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/pos_viewmodel.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../absensi/kamera_lokasi_view.dart';
import '../auth/login_view.dart';
import '../inventory/stok_view.dart';

class PosKasirView extends StatelessWidget {
  const PosKasirView({super.key});

  Future<void> _eksekusiTransaksi(
    BuildContext rootContext,
    PosViewModel posVm,
    AuthViewModel authVm,
    String metode, {
    required int totalTagihan,
    required List daftarItemStruk,
    String infoTambahan = '',
  }) async {
    final msg = await posVm.prosesPembayaran(
      metode: metode,
      kasirId: authVm.currentUser?.userId ?? 'USR-KASIR',
    );
    if (!rootContext.mounted) return;
    await rootContext.read<InventoryViewModel>().potongStokOtomatis();
    if (!rootContext.mounted) return;

    await showDialog(
      context: rootContext,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (successCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.green,
                  child: Icon(
                    Icons.check_rounded,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Transaksi Berhasil!',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const Text(
                  'Warung Makan Pawon Cengek',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const Divider(height: 20),
                ...daftarItemStruk.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${item['nama']} x${item['qty']}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          'Rp ${item['subtotal']}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Bayar',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Rp $totalTagihan',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.deepOrange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Metode'),
                    Text(
                      metode,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                if (infoTambahan.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Keterangan'),
                      Text(
                        infoTambahan,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Text(
                    msg,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade900,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(44),
                ),
                onPressed: () => Navigator.of(successCtx).pop(),
                child: const Text('Selesai & Tutup Struk'),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _tampilkanDialogCash(
    BuildContext context,
    PosViewModel posVm,
    AuthViewModel authVm,
  ) async {
    final total = posVm.totalBayar;
    final salinanItem = posVm.itemKeranjang
        .map((e) => {
              'nama': e.namaMenu,
              'qty': e.jumlahPorsi,
              'subtotal': e.subtotal,
            })
        .toList();
    final uangController = TextEditingController(text: total.toString());
    int kembalian = 0;

    final dikonfirmasi = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            final uangDibayar = int.tryParse(uangController.text) ?? 0;
            kembalian = uangDibayar - total;

            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.payments, color: Colors.green),
                  SizedBox(width: 8),
                  Text('Pembayaran Tunai (Cash)'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Tagihan: Rp $total',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: uangController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Uang Tunai Diterima (Rp)',
                      border: OutlineInputBorder(),
                      prefixText: 'Rp ',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    kembalian >= 0
                        ? 'Kembalian: Rp $kembalian'
                        : 'Uang tunai kurang Rp ${kembalian.abs()}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: kembalian >= 0 ? Colors.green : Colors.red,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: kembalian < 0
                      ? null
                      : () => Navigator.of(dialogCtx).pop(true),
                  child: const Text('Selesaikan Bayar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (dikonfirmasi == true && context.mounted) {
      await _eksekusiTransaksi(
        context,
        posVm,
        authVm,
        'Cash',
        totalTagihan: total,
        daftarItemStruk: salinanItem,
        infoTambahan: 'Kembalian: Rp $kembalian',
      );
    }
  }

  Future<void> _tampilkanDialogQris(
    BuildContext context,
    PosViewModel posVm,
    AuthViewModel authVm,
  ) async {
    final total = posVm.totalBayar;
    final salinanItem = posVm.itemKeranjang
        .map((e) => {
              'nama': e.namaMenu,
              'qty': e.jumlahPorsi,
              'subtotal': e.subtotal,
            })
        .toList();

    final dikonfirmasi = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.qr_code_2, color: Colors.deepOrange),
              SizedBox(width: 8),
              Text('Scan QRIS Pawon Cengek'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Minta pelanggan memindai kode QR di bawah ini:',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.deepOrange, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.qr_code_2,
                      size: 160,
                      color: Colors.black87,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'NMID: ID102026PAWONCENGEK',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Total Pembayaran: Rp $total',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepOrange,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepOrange,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Konfirmasi Sudah Bayar'),
            ),
          ],
        );
      },
    );

    if (dikonfirmasi == true && context.mounted) {
      await _eksekusiTransaksi(
        context,
        posVm,
        authVm,
        'QRIS',
        totalTagihan: total,
        daftarItemStruk: salinanItem,
        infoTambahan: 'QRIS Lunas',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final posVm = context.watch<PosViewModel>();
    final authVm = context.watch<AuthViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('POS Kasir — Pawon Cengek'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Sinkronkan Offline',
            icon: Badge(
              label: Text('${posVm.jumlahOfflinePending}'),
              isLabelVisible: posVm.jumlahOfflinePending > 0,
              child: const Icon(Icons.sync),
            ),
            onPressed: () => posVm.sinkronManual(),
          ),
          IconButton(
            tooltip: 'Absensi Kamera & Lokasi',
            icon: const Icon(Icons.camera_alt),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => KameraLokasiView(
                  namaKaryawan:
                      authVm.currentUser?.userId ?? 'Kasir Pawon Cengek',
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Cek Stok & LBS/Sensor',
            icon: const Icon(Icons.inventory_2),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StokView()),
            ),
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () {
              authVm.logout();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginView()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: posVm.jumlahOfflinePending > 0
                ? Colors.amber.shade100
                : Colors.green.shade50,
            child: Text(
              'Status: ${posVm.statusKoneksi}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: posVm.daftarMenu.length,
              itemBuilder: (context, index) {
                final menu = posVm.daftarMenu[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.deepOrange.shade100,
                      child: const Icon(
                        Icons.fastfood,
                        color: Colors.deepOrange,
                      ),
                    ),
                    title: Text(
                      menu.namaMenu,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('${menu.kategori} • Rp ${menu.harga}'),
                    trailing: ElevatedButton(
                      onPressed: () => posVm.tambahKeKeranjang(menu),
                      child: const Text('+ Tambah'),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (posVm.itemKeranjang.isNotEmpty)
                  SizedBox(
                    height: 80,
                    child: ListView(
                      children: posVm.itemKeranjang
                          .map(
                            (item) => Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${item.namaMenu} x${item.jumlahPorsi}'),
                                Text('Rp ${item.subtotal}'),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Bayar:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Rp ${posVm.totalBayar}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepOrange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.payments),
                        label: const Text('Bayar Cash'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed:
                            posVm.isProcessing || posVm.itemKeranjang.isEmpty
                                ? null
                                : () => _tampilkanDialogCash(
                                      context,
                                      posVm,
                                      authVm,
                                    ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.qr_code_2),
                        label: const Text('Bayar QRIS'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepOrange,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed:
                            posVm.isProcessing || posVm.itemKeranjang.isEmpty
                                ? null
                                : () => _tampilkanDialogQris(
                                      context,
                                      posVm,
                                      authVm,
                                    ),
                      ), ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
} 