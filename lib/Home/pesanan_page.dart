import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class PesananPage extends StatefulWidget {
  const PesananPage({super.key});

  @override
  State<PesananPage> createState() => _PesananPageState();
}

class _PesananPageState extends State<PesananPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _orders = [];

  static const _defaultMobileBase = 'https://pmv9xlsz-3001.asse.devtunnels.ms';
  static const _defaultLocalBase = 'http://localhost:3001';

  String get _carsApiUrl {
    final isMobile = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final baseUrl = isMobile ? _defaultMobileBase : _defaultLocalBase;
    return '$baseUrl/api/cars';
  }

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  String _formatRupiah(dynamic price) {
    final numVal = double.tryParse(price?.toString() ?? '0')?.toInt() ?? 0;
    final str = numVal.toString();
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return 'Rp ${str.replaceAllMapped(reg, (m) => '${m[1]}.')}';
  }

  Future<void> _fetchOrders() async {
    setState(() => _isLoading = true);
    try {
      final res = await http.get(Uri.parse(_carsApiUrl));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final List rawList = decoded is List
            ? decoded
            : (decoded['data'] ?? decoded['cars'] ?? []);
        final allCars = rawList.cast<Map<String, dynamic>>();
        final rented = allCars.where((c) => c['status'] != 'available').toList();

        setState(() {
          _orders = rented.map((car) {
            final brand = car['brand'] ?? '';
            final model = car['model'] ?? car['name'] ?? 'Mobil';
            final plate = car['license_plate'] ?? '-';
            final status = (car['status'] ?? 'rented').toString();
            final isActive = status == 'rented' || status == 'ongoing' || status == 'pending';
            return {
              'id': 'RNT-${car['id'] ?? '-'}',
              'car': '$brand $model · $plate'.trim(),
              'schedule': car['rental_schedule'] ?? 'Sedang Berjalan',
              'status': status == 'pending'
                  ? 'Menunggu Persetujuan'
                  : (isActive ? 'Sedang Disewa' : 'Selesai'),
              'price': _formatRupiah(car['price_per_day'] ?? car['price']),
              'isActive': isActive,
            };
          }).toList();
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _fetchOrders,
      color: const Color(0xFF111827),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'PESANAN SAYA',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Riwayat & Status Sewa',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 18),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF111827)),
              ),
            )
          else if (_orders.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: const Column(
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 36, color: Color(0xFF9CA3AF)),
                  SizedBox(height: 10),
                  Text(
                    'Belum ada pesanan sewa',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF111827),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Unit yang kamu sewa akan muncul di sini.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            )
          else
            ..._orders.map((order) {
              final isActive = order['isActive'] == true;
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          order['id'].toString(),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFD9532F),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isActive
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            order['status'].toString(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isActive
                                  ? const Color(0xFF059669)
                                  : const Color(0xFF4B5563),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      order['car'].toString(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order['schedule'].toString(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: Color(0xFFF3F4F6), height: 1),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Biaya / Hari',
                          style:
                              TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                        ),
                        Text(
                          order['price'].toString(),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
