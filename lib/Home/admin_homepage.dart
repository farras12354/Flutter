import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'landingpage.dart';
import 'login.dart';
import 'tambah_mobil.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  int _selectedTab = 0;
  bool _isLoading = true;
  int _totalUnits = 0;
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
    _fetchRentedCars();
  }

  String _formatRupiah(dynamic price) {
    final numVal = double.tryParse(price?.toString() ?? '0')?.toInt() ?? 0;
    final str = numVal.toString();
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return 'Rp ${str.replaceAllMapped(reg, (m) => '${m[1]}.')}';
  }

  Future<void> _fetchRentedCars() async {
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
          _totalUnits = allCars.length;
          _orders = rented.map((car) {
            final brand = car['brand'] ?? '';
            final model = car['model'] ?? car['name'] ?? 'Mobil';
            final plate = car['license_plate'] ?? '-';
            final status = (car['status'] ?? 'rented').toString();
            final isPending = status == 'pending';
            return {
              'id': 'RNT-${car['id'] ?? '-'}',
              'customer': car['renter_name'] ?? 'Penyewa',
              'car': '$brand $model · $plate'.trim(),
              'schedule': car['rental_schedule'] ?? 'Sedang Berjalan',
              'status': isPending ? 'Menunggu Persetujuan Pemilik' : 'Sedang Disewa',
              'price': _formatRupiah(car['price_per_day'] ?? car['price']),
              'payment': isPending ? null : 'Status: $status',
              'pending': isPending,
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

  void _handleOrderAction(int index, bool approve) {
    setState(() {
      _orders[index]['pending'] = false;
      _orders[index]['status'] =
          approve ? 'Disetujui · Menunggu Pengambilan' : 'Ditolak';
    });
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _orders.where((o) => o['pending'] == true).length;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      floatingActionButton: _selectedTab == 1
          ? FloatingActionButton.extended(
              elevation: 0,
              backgroundColor: const Color(0xFF111827),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TambahMobilPage()),
                );
              },
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: const Text(
                'Tambah Unit',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            )
          : null,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        onTap: (idx) => setState(() => _selectedTab = idx),
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF111827),
        unselectedItemColor: const Color(0xFF6B7280),
        selectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'Order & Ringkasan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.directions_car_outlined),
            label: 'Kelola Unit',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchRentedCars,
          color: const Color(0xFF111827),
          child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MITRA POOL · CIBUBUR & DEPOK',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Cibubur Auto',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF111827),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'PEMILIK',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Keluar',
                      onPressed: () {
                        UserSession.currentUserEmail = '';
                        UserSession.currentUserRole = 'customer';
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (_) => const CarRentalLandingPage(),
                          ),
                          (route) => false,
                        );
                      },
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: Color(0xFF111827),
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Dark Summary Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PENDAPATAN PERIODE INI',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Rp 1.920.000',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(color: Color(0xFF374151), height: 1),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Unit Sedang Disewa',
                              style: TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_orders.length} / $_totalUnits Unit',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Perlu Tindakan',
                              style: TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$pendingCount Antrean',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFF59E0B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Section Title
            Text(
              'ANTREAN OPERASIONAL (${_orders.length})',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 12),

            // Order Cards
            ...List.generate(_orders.length, (index) {
              final order = _orders[index];
              final isPending = order['pending'] == true;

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
                          order['id'],
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFD9532F),
                          ),
                        ),
                        Text(
                          order['price'],
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      order['customer'],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order['car'],
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Jadwal:', style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
                              Text(
                                order['schedule'],
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF111827)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Status:', style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
                              Text(
                                order['status'],
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF111827)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (order['payment'] != null) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          order['payment'],
                          style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                        ),
                      ),
                    ],
                    if (isPending) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _handleOrderAction(index, false),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF374151),
                                side: const BorderSide(color: Color(0xFFE5E7EB)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: const Text('Tolak', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _handleOrderAction(index, true),
                              style: ElevatedButton.styleFrom(
                                elevation: 0,
                                backgroundColor: const Color(0xFF047857),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: const Text('Setujui Sewa', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
          ),
        ),
      ),
    );
  }
}
