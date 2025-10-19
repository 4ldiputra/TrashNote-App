import 'package:flutter/material.dart';
import 'package:iuran_sampah_app/models/billing_period.dart';
import 'package:iuran_sampah_app/models/payment.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/payment_provider.dart';
import '../widgets/loading_widget.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import 'payment_screen.dart';
import 'payment_history_screen.dart';
import 'profile_screen.dart';
import 'schedule_screen.dart';
import 'calendar_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadInitialData();
    }
  }

  Future<void> _loadInitialData() async {
    final paymentProvider = context.read<PaymentProvider>();
    await paymentProvider.refreshData();
  }

  List<Widget> get _pages => [
        const _DashboardPage(),
        const PaymentHistoryScreen(),
        const CalendarScreen(),
        const ScheduleScreen(),
        const ProfileScreen(),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: Colors.grey,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Riwayat'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today), label: 'Kalender'),
          BottomNavigationBarItem(icon: Icon(Icons.schedule), label: 'Jadwal'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

class _DashboardPage extends StatelessWidget {
  const _DashboardPage();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await context.read<PaymentProvider>().refreshData();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Selamat Datang,',
                              style:
                                  TextStyle(fontSize: 14, color: Colors.grey)),
                          const SizedBox(height: 4),
                          Text(user?.name ?? 'User',
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary)),
                          if (user?.rtRw != null)
                            Text(
                              '${user!.rtRw!}',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.grey),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person,
                          color: Colors.white, size: 30),
                    ),
                  ],
                ),
                const SizedBox(height: 30),

                // Current Bill Card
                Consumer<PaymentProvider>(
                  builder: (context, paymentProvider, _) {
                    if (paymentProvider.isLoading) {
                      return const LoadingWidget(message: 'Memuat data...');
                    }
                    if (paymentProvider.error != null) {
                      return _buildErrorCard(paymentProvider.error!,
                          () => paymentProvider.refreshData());
                    }
                    final currentBill = paymentProvider.currentBill;
                    final currentPeriod = paymentProvider.currentPeriod;
                    if (currentPeriod == null) {
                      return _buildInfoCard('Belum ada periode tagihan aktif');
                    }
                    return _buildCurrentBillCard(
                        context, currentBill, currentPeriod);
                  },
                ),
                const SizedBox(height: 30),

                // Quick Actions
                const Text('Menu Utama',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildMenuCard(
                        context,
                        'Riwayat Pembayaran',
                        Icons.history,
                        AppColors.secondary,
                        () {
                          (context.findAncestorStateOfType<
                                  _DashboardScreenState>())
                              ?.setState(() {
                            (context.findAncestorStateOfType<
                                    _DashboardScreenState>())!
                                ._selectedIndex = 1;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildMenuCard(
                        context,
                        'Kalender',
                        Icons.calendar_today,
                        AppColors.primary,
                        () {
                          (context.findAncestorStateOfType<
                                  _DashboardScreenState>())
                              ?.setState(() {
                            (context.findAncestorStateOfType<
                                    _DashboardScreenState>())!
                                ._selectedIndex = 2;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildMenuCard(
                        context,
                        'Jadwal Angkut',
                        Icons.schedule,
                        Colors.orange,
                        () {
                          (context.findAncestorStateOfType<
                                  _DashboardScreenState>())
                              ?.setState(() {
                            (context.findAncestorStateOfType<
                                    _DashboardScreenState>())!
                                ._selectedIndex = 3;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildMenuCard(
                        context,
                        'Bantuan',
                        Icons.help_outline,
                        AppColors.accent,
                        () {
                          _showHelpDialog(context);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ================== HELPER WIDGETS ==================
  Widget _buildCurrentBillCard(
      BuildContext context, Payment? payment, BillingPeriod period) {
    if (payment == null) {
      return _buildNewPaymentCard(context, period);
    }

    Color cardColor;
    String statusText;
    String actionText;
    VoidCallback? onAction;

    if (payment.isVerified) {
      cardColor = AppColors.success;
      statusText = 'Pembayaran Terverifikasi';
      actionText = 'Lunas';
      onAction = null;
    } else if (payment.isPending) {
      cardColor = AppColors.warning;
      statusText = 'Menunggu Verifikasi';
      actionText = 'Dalam Proses';
      onAction = null;
    } else if (payment.isRejected) {
      cardColor = AppColors.error;
      statusText = 'Pembayaran Ditolak';
      actionText = 'Upload Ulang';
      onAction = () {
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const PaymentScreen()));
      };
    } else {
      final isOverdue = period.dueDate.isBefore(DateTime.now());
      cardColor = isOverdue ? AppColors.error : AppColors.primary;
      statusText = isOverdue ? 'Pembayaran Terlambat' : 'Belum Dibayar';
      actionText = 'Bayar Sekarang';
      onAction = () {
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const PaymentScreen()));
      };
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cardColor, cardColor.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(
              child: Text(statusText,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500)),
            ),
            if (payment.isVerified)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: Colors.white, size: 16),
                    SizedBox(width: 4),
                    Text('LUNAS',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
          ]),
          const SizedBox(height: 8),
          Text(period.periodName,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Jumlah Tagihan',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
              Text(Helpers.formatCurrency(payment.amount),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
            ]),
            if (payment.paymentDate != null)
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                const Text('Tgl Bayar',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                Text(Helpers.formatDate(payment.paymentDate!),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ]),
          ]),
          const SizedBox(height: 12),
          Text('Jatuh tempo: ${Helpers.formatDate(period.dueDate)}',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          if (payment.notes != null && payment.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6)),
              child: Text('Catatan: ${payment.notes!}',
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
            ),
          ],
          if (onAction != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: cardColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(actionText,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNewPaymentCard(BuildContext context, BillingPeriod period) {
    final isOverdue = period.dueDate.isBefore(DateTime.now());
    final cardColor = isOverdue ? AppColors.error : AppColors.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [cardColor, cardColor.withOpacity(0.8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isOverdue ? 'Pembayaran Terlambat!' : 'Tagihan Baru',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Text(period.periodName,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Text('Jumlah Tagihan: ${Helpers.formatCurrency(period.amount)}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text('Jatuh tempo: ${Helpers.formatDate(period.dueDate)}',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context)
                    .push(MaterialPageRoute(
                        builder: (_) => const PaymentScreen()))
                    .then((_) => context.read<PaymentProvider>().refreshData());
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: cardColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8))),
              child: const Text('Bayar Sekarang',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String message, VoidCallback onRetry) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
          const SizedBox(height: 12),
          Text(message,
              style: TextStyle(color: Colors.red.shade700, fontSize: 16),
              textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('Coba Lagi')),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Icon(Icons.info_outline, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(message,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context, String title, IconData icon,
      Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 8,
                  offset: const Offset(0, 2))
            ]),
        child: Column(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 12),
            Text(title,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Bantuan'),
          content: const Text(
            'Untuk bantuan lebih lanjut, hubungi:\n\n'
            '• Admin RT: 0812-XXXX-XXXX\n'
            '• Layanan Pelanggan: 0800-XXXX-XXXX',
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Tutup')),
          ],
        );
      },
    );
  }
}
