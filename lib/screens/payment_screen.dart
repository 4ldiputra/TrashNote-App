import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/payment_provider.dart';
import '../models/payment.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/loading_widget.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({Key? key}) : super(key: key);

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _dateController = TextEditingController();
  final _picker = ImagePicker();
  File? _proofImage;
  DateTime _selectedDate = DateTime.now();
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPaymentStatus();
    });
  }

  void _checkPaymentStatus() {
    final paymentProvider = context.read<PaymentProvider>();
    final currentBill = paymentProvider.currentBill;
    final currentPeriod = paymentProvider.currentPeriod;

    // Check conditions where user CANNOT upload payment
    if (currentPeriod == null) {
      _showCannotUploadDialog('Tidak ada periode tagihan yang tersedia.');
      return;
    }

    // User CAN upload if:
    // 1. No payment exists yet (currentBill == null)
    // 2. Payment exists but is rejected (can re-upload)
    // 3. Payment exists but is pending (can re-upload - though this might be optional based on business logic)
    
    // User CANNOT upload if:
    // 1. Payment is already verified
    if (currentBill != null && currentBill.isVerified) {
      _showCannotUploadDialog('Pembayaran untuk periode ini sudah terverifikasi.');
      return;
    }

    // If we reach here, user can upload payment
    _initializeForm();
  }

  void _initializeForm() {
    final paymentProvider = context.read<PaymentProvider>();
    final currentBill = paymentProvider.currentBill;
    final currentPeriod = paymentProvider.currentPeriod;

    if (currentPeriod != null) {
      // Use billing period amount if no payment exists, otherwise use existing payment amount
      final amount = currentBill?.amount ?? currentPeriod.amount;
      _amountController.text = amount.toString();
      
      // If re-uploading rejected payment, use the original payment date
      // Otherwise use current date
      if (currentBill != null && currentBill.isRejected) {
        _selectedDate = currentBill.paymentDate ?? DateTime.now();
      } else {
        _selectedDate = DateTime.now();
      }
      
      _dateController.text = Helpers.formatDate(_selectedDate);
      setState(() {
        _isInitialized = true;
      });
    }
  }

  void _showCannotUploadDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Informasi'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                Navigator.of(context).pop(); // Close payment screen
              },
              child: const Text('Kembali'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = Helpers.formatDate(picked);
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        setState(() {
          _proofImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error mengambil gambar: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        setState(() {
          _proofImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error memilih gambar: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Ambil Foto'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImageFromGallery();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submitPayment() async {
    if (!_formKey.currentState!.validate()) return;

    if (_proofImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan upload bukti pembayaran'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final paymentProvider = context.read<PaymentProvider>();
    final currentPeriod = paymentProvider.currentPeriod;

    if (currentPeriod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data periode tagihan tidak ditemukan'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Show confirmation dialog
    final confirmed = await _showConfirmationDialog();
    if (!confirmed) return;

    final error = await paymentProvider.uploadPayment(
      billingPeriodId: currentPeriod.id,
      amount: double.parse(_amountController.text),
      paymentDate: _selectedDate,
      proofImage: _proofImage!,
    );

    if (!mounted) return;

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Pembayaran berhasil diupload! Menunggu verifikasi admin.'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<bool> _showConfirmationDialog() async {
    final paymentProvider = context.read<PaymentProvider>();
    final currentBill = paymentProvider.currentBill;
    final isReupload = currentBill != null && currentBill.isRejected;

    return await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text(isReupload ? 'Konfirmasi Upload Ulang' : 'Konfirmasi Pembayaran'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isReupload 
                    ? 'Apakah Anda yakin ingin mengupload ulang pembayaran ini?'
                    : 'Apakah Anda yakin ingin mengupload pembayaran ini?'),
                  const SizedBox(height: 16),
                  Text(
                      'Jumlah: ${Helpers.formatCurrency(double.parse(_amountController.text))}'),
                  Text('Tanggal: ${_dateController.text}'),
                  const SizedBox(height: 8),
                  Text(
                    isReupload 
                      ? 'Pembayaran sebelumnya akan diganti dengan yang baru.'
                      : 'Pastikan data sudah benar. Setelah diupload, Anda tidak dapat mengubahnya.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.orange,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(isReupload ? 'Ya, Upload Ulang' : 'Ya, Upload'),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bayar Iuran'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.primary,
      ),
      body: Consumer<PaymentProvider>(
        builder: (context, paymentProvider, child) {
          if (paymentProvider.isLoading && !_isInitialized) {
            return const LoadingWidget(
                message: 'Memeriksa status pembayaran...');
          }

          if (!_isInitialized) {
            return const SizedBox.shrink();
          }

          final currentBill = paymentProvider.currentBill;
          final currentPeriod = paymentProvider.currentPeriod;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bill Info Card
                if (currentPeriod != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Detail Tagihan',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            const Spacer(),
                            // Status indicator
                            if (currentBill != null) 
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12, 
                                  vertical: 6
                                ),
                                decoration: BoxDecoration(
                                  color: currentBill.isVerified 
                                    ? Colors.green 
                                    : currentBill.isRejected 
                                      ? Colors.red 
                                      : Colors.orange,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  currentBill.isVerified 
                                    ? 'Terverifikasi' 
                                    : currentBill.isRejected 
                                      ? 'Ditolak' 
                                      : 'Menunggu',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Periode:'),
                            Text(
                              currentPeriod.periodName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Jumlah:'),
                            Text(
                              Helpers.formatCurrency(
                                  currentBill?.amount ?? currentPeriod.amount),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Jatuh Tempo:'),
                            Text(
                              Helpers.formatDate(currentPeriod.dueDate),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: currentPeriod.dueDate
                                        .isBefore(DateTime.now())
                                    ? AppColors.error
                                    : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        
                        // Show rejection reason if payment was rejected
                        if (currentBill?.isRejected == true &&
                            currentBill?.notes != null &&
                            currentBill!.notes!.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.warning_rounded,
                                      color: Colors.red.shade600,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Pembayaran Ditolak',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.error,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Alasan:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.error,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  currentBill!.notes!,
                                  style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontSize: 13,
                                    height: 1.3,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: Colors.blue.shade200),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        color: Colors.blue.shade600,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Silakan upload ulang bukti pembayaran yang benar',
                                          style: TextStyle(
                                            color: Colors.blue.shade700,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Show pending status info
                        if (currentBill?.isPending == true) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  color: Colors.orange.shade600,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Menunggu Verifikasi',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.orange,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Pembayaran Anda sedang diverifikasi oleh admin',
                                        style: TextStyle(
                                          color: Colors.orange.shade700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                const SizedBox(height: 30),

                // Payment Form - Show form for new payment or rejected payment re-upload
                if (currentBill == null || currentBill.isRejected)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentBill?.isRejected == true 
                              ? 'Upload Ulang Pembayaran'
                              : 'Form Pembayaran',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          if (currentBill?.isRejected == true) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Silakan upload ulang bukti pembayaran yang benar',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          CustomTextField(
                            label: 'Jumlah Pembayaran',
                            controller: _amountController,
                            keyboardType: TextInputType.number,
                            enabled: false,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Jumlah tidak boleh kosong';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          CustomTextField(
                            label: 'Tanggal Pembayaran',
                            controller: _dateController,
                            enabled: false,
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.calendar_today),
                              onPressed: _selectDate,
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Tanggal tidak boleh kosong';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          // Proof Image Section
                          const Text(
                            'Bukti Pembayaran',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: _showImagePickerOptions,
                            child: Container(
                              width: double.infinity,
                              height: _proofImage != null ? 200 : 120,
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                                color: Colors.grey.shade50,
                              ),
                              child: _proofImage != null
                                  ? Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.file(
                                            _proofImage!,
                                            width: double.infinity,
                                            height: 200,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: GestureDetector(
                                            onTap: () => setState(
                                                () => _proofImage = null),
                                            child: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: const BoxDecoration(
                                                color: Colors.red,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.close,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : const Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.cloud_upload_outlined,
                                          size: 40,
                                          color: Colors.grey,
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Tap untuk upload bukti pembayaran',
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),

                          const SizedBox(height: 30),
                          Consumer<PaymentProvider>(
                            builder: (context, provider, _) {
                              return CustomButton(
                                text: currentBill?.isRejected == true 
                                  ? 'Upload Ulang Pembayaran'
                                  : 'Upload Pembayaran',
                                onPressed: _submitPayment,
                                isLoading: provider.isLoading,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                // Show message for pending payments
                if (currentBill?.isPending == true)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 48,
                          color: Colors.orange.shade600,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Pembayaran Sedang Diverifikasi',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Pembayaran Anda sedang dalam proses verifikasi oleh admin. Silakan tunggu konfirmasi.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.orange.shade700,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 20),

                // Payment Instructions
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: AppColors.accent.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Petunjuk Pembayaran',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        '1. Transfer ke rekening:\n   BCA 1234567890 a.n RT 01\n\n'
                        '2. Upload foto bukti transfer yang jelas\n\n'
                        '3. Tunggu verifikasi dari admin\n\n'
                        '4. Jika ditolak, Anda bisa upload ulang\n\n'
                        '5. Pembayaran akan dikonfirmasi via notifikasi',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}