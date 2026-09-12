import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class AdminSettingsPage extends StatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  State<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends State<AdminSettingsPage> {
  final _systemNameController = TextEditingController(text: 'ฟู้ดคอร์ทแคร์ FoodCourtCare');
  int _orderTimeout = 10;
  bool _maintenanceMode = false;
  
  String _openHour = '09:00';
  String _closeHour = '20:00';

  @override
  void dispose() {
    _systemNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'ตั้งค่าระบบแพลตฟอร์มศูนย์อาหาร (System Settings)',
          style: TextStyle(color: AppTheme.textDarkGray, fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(24.0),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 900;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left: General settings card
                Expanded(
                  flex: isWide ? 6 : 10,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle('การตั้งค่าทั่วไป (General Settings)'),
                      const SizedBox(height: 12),
                      _buildGeneralSettingsCard(),
                      const SizedBox(height: 24),
                      
                      _buildSectionTitle('ขีดจำกัดเวลาและสิทธิ์การทำงาน'),
                      const SizedBox(height: 12),
                      _buildLimitsCard(),
                    ],
                  ),
                ),
                if (isWide) const SizedBox(width: 24),
                // Right: Security & Maintenance card
                if (isWide)
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle('ความปลอดภัย & โหมดการบริการ'),
                        const SizedBox(height: 12),
                        _buildSecurityCard(),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  // Narrow screen support
  LayoutBuilder _buildSectionTitle(String text) {
    return LayoutBuilder(
      builder: (context, constraints) => Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
      ),
    );
  }

  Widget _buildGeneralSettingsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.01),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // System name
          const Text('ชื่อแพลตฟอร์ม (System Name)', style: TextStyle(fontSize: 11.5, color: AppTheme.textMediumGray, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          TextField(
            controller: _systemNameController,
            style: const TextStyle(fontSize: 12.5),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
            ),
          ),
          const SizedBox(height: 16),

          // Business Hours pickers
          const Text('เวลาทำการศูนย์อาหาร (Platform Hours)', style: TextStyle(fontSize: 11.5, color: AppTheme.textMediumGray, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildTimePickerRow('เวลาเปิดแพลตฟอร์ม', _openHour, () => _selectTime(true)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildTimePickerRow('เวลาปิดแพลตฟอร์ม', _closeHour, () => _selectTime(false)),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Tax and fees warnings
          const Text('อัตราภาษีและค่าธรรมเนียมของระบบ', style: TextStyle(fontSize: 11.5, color: AppTheme.textMediumGray, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Column(
              children: [
                _buildFeeRow('ภาษีมูลค่าเพิ่ม (VAT 7%)', '0.00 % (ไม่ได้เปิดใช้งาน)', 'ยกเว้นภาษีตามนโยบายสนับสนุนแพลตฟอร์ม'),
                const Divider(height: 16, color: Color(0xFFE5E7EB)),
                _buildFeeRow('ค่าบริการระบบ (Service Charge)', '0.00 % (ไม่ได้เปิดใช้งาน)', 'งดเก็บค่าบริการเพื่อช่วยเหลือร้านค้า'),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Save button
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('บันทึกการตั้งค่าระบบเรียบร้อยแล้ว'), backgroundColor: Colors.green),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: const Text('บันทึกการตั้งค่าระบบ', style: TextStyle(fontSize: 12.5, color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimePickerRow(String label, String value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE5E7EB)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 9.5, color: AppTheme.textLightGray, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray)),
              ],
            ),
            const Icon(Icons.access_time_rounded, size: 16, color: AppTheme.primaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildFeeRow(String label, String val, String subtitle) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 10, color: AppTheme.textMediumGray)),
          ],
        ),
        Text(val, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppTheme.textMediumGray)),
      ],
    );
  }

  Widget _buildLimitsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.01),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('เวลาชำระเงินออเดอร์หมดอายุ (นาที)', style: TextStyle(fontSize: 12.5, color: AppTheme.textMediumGray)),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline_rounded, color: AppTheme.primaryColor, size: 22),
                    onPressed: () => setState(() => _orderTimeout = _orderTimeout > 1 ? _orderTimeout - 1 : 1),
                  ),
                  Text('$_orderTimeout นาที', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textDarkGray)),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline_rounded, color: AppTheme.primaryColor, size: 22),
                    onPressed: () => setState(() => _orderTimeout = _orderTimeout + 1),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.01),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('เปิดใช้งานระบบซ่อมบำรุงแพลตฟอร์ม (Maintenance Mode)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textDarkGray)),
                    const SizedBox(height: 4),
                    Text(
                      _maintenanceMode ? 'ผู้ใช้ทั่วไปจะไม่สามารถส่งมอบสั่งอาหารคิวได้' : 'แพลตฟอร์มศูนย์อาหารเปิดให้บริการตามปกติ',
                      style: TextStyle(color: _maintenanceMode ? Colors.redAccent : Colors.green, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _maintenanceMode,
                activeTrackColor: AppTheme.primaryColor,
                activeThumbColor: Colors.white,
                onChanged: (val) {
                  setState(() {
                    _maintenanceMode = val;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_maintenanceMode ? 'เปิดโหมดซ่อมบำรุงแพลตฟอร์มแล้ว' : 'ปิดโหมดซ่อมบำรุงแล้ว'),
                      backgroundColor: AppTheme.primaryColor,
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _selectTime(bool isOpenTime) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isOpenTime ? const TimeOfDay(hour: 9, minute: 0) : const TimeOfDay(hour: 20, minute: 0),
    );
    if (picked != null) {
      final timeStr = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        if (isOpenTime) {
          _openHour = timeStr;
        } else {
          _closeHour = timeStr;
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('อัปเดตเวลาทำการระบบเป็น $timeStr น. เรียบร้อยแล้ว'),
            backgroundColor: AppTheme.primaryColor,
          ),
        );
      }
    }
  }
}
