import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key});

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  String _selectedReportType = 'sales';
  String _selectedDateRange = '7';
  bool _isLoading = false;
  List<Map<String, dynamic>> _reportData = [];

  final List<Map<String, String>> _reportTypes = [
    {'val': 'sales', 'label': 'รายงานยอดขายและรายรับ (Sales & Revenue)'},
    {'val': 'vendors', 'label': 'รายงานประสิทธิภาพร้านค้า (Vendor Performance)'},
    {'val': 'kitchen', 'label': 'รายงานคำสั่งซื้อและครัว (Orders & Kitchen Report)'},
    {'val': 'inventory', 'label': 'รายงานคลังและวัตถุดิบ (Inventory Usage)'},
  ];

  void _generateReport() async {
    setState(() {
      _isLoading = true;
    });

    await Future.delayed(const Duration(milliseconds: 650));

    setState(() {
      _isLoading = false;
      if (_selectedReportType == 'sales') {
        _reportData = [
          {'name': 'ยอดขายรวม (Gross Revenue)', 'value': '158,400.00 บาท'},
          {'name': 'ภาษีมูลค่าเพิ่ม (VAT)', 'value': '0.00 บาท (ไม่ได้เปิดใช้งาน)'},
          {'name': 'ค่าบริการระบบ (Service Charge)', 'value': '0.00 บาท (ไม่ได้เปิดใช้งาน)'},
          {'name': 'รายได้สุทธิ (Net Revenue)', 'value': '158,400.00 บาท'},
          {'name': 'ออเดอร์ทั้งหมด (Total Orders)', 'value': '640 ออเดอร์'},
        ];
      } else if (_selectedReportType == 'vendors') {
        _reportData = [
          {'name': 'ร้านค้าที่มียอดขายสูงสุด', 'value': 'ร้านกระทะเหล็ก เด็กมอ'},
          {'name': 'เวลารอปรุงเฉลี่ยศูนย์อาหาร', 'value': '8.2 นาที'},
          {'name': 'อัตราเสร็จสิ้นตามกำหนด', 'value': '99.5%'},
          {'name': 'ความพึงพอใจเฉลี่ย', 'value': '4.9 / 5.0'},
        ];
      } else if (_selectedReportType == 'kitchen') {
        _reportData = [
          {'name': 'เวลารอเตรียมอาหารเฉลี่ย', 'value': '6.4 นาที'},
          {'name': 'สเตชั่นคิวยุ่งยากสุด', 'value': 'ร้านลีนแอนด์กรีน (Stall 02)'},
          {'name': 'อัตราเสิร์ฟตามกําหนดคิว', 'value': '95.6%'},
        ];
      } else {
        // inventory
        _reportData = [
          {'name': 'จำนวนประเภทวัตถุดิบในคลัง', 'value': '45 รายการ'},
          {'name': 'สัดส่วนไอเทมที่ต้องสั่งเพิ่ม', 'value': '4 รายการ'},
          {'name': 'มูลค่าคลังประเมินเบื้องต้น', 'value': '18,400.00 บาท'},
        ];
      }
    });
  }

  void _exportReport(String format) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('กำลังรวบรวมข้อมูลเพื่อส่งออกรายงานรูปแบบ $format... กรุณารอสักครู่'),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _generateReport();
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
          'รายงานระบบส่งออก (BI Reports Platform)',
          style: TextStyle(color: AppTheme.textDarkGray, fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Filters and Exports Card container
            Container(
              padding: const EdgeInsets.all(24),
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
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth > 650;
                      return Flex(
                        direction: isWide ? Axis.horizontal : Axis.vertical,
                        children: [
                          Expanded(
                            flex: isWide ? 1 : 0,
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedReportType,
                              style: const TextStyle(fontSize: 13, color: AppTheme.textDarkGray),
                              decoration: const InputDecoration(
                                labelText: 'ประเภทรายงาน (Report Type)',
                                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              ),
                              items: _reportTypes.map((type) {
                                return DropdownMenuItem<String>(
                                  value: type['val'],
                                  child: Text(type['label']!),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedReportType = val);
                                  _generateReport();
                                }
                              },
                            ),
                          ),
                          if (isWide) const SizedBox(width: 16),
                          if (!isWide) const SizedBox(height: 14),
                          Expanded(
                            flex: isWide ? 1 : 0,
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedDateRange,
                              style: const TextStyle(fontSize: 13, color: AppTheme.textDarkGray),
                              decoration: const InputDecoration(
                                labelText: 'ช่วงเวลาสถิติ (Date Range)',
                                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              ),
                              items: const [
                                DropdownMenuItem(value: '1', child: Text('วันนี้ (Today)')),
                                DropdownMenuItem(value: '7', child: Text('7 วันที่ผ่านมา (Last 7 Days)')),
                                DropdownMenuItem(value: '30', child: Text('30 วันที่ผ่านมา (Last 30 Days)')),
                                DropdownMenuItem(value: '365', child: Text('1 ปีที่ผ่านมา (Last 1 Year)')),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedDateRange = val);
                                  _generateReport();
                                }
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  const Divider(color: Color(0xFFF3F4F6)),
                  const SizedBox(height: 12),
                  
                  // Export buttons
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth > 800;
                      return Flex(
                        direction: isWide ? Axis.horizontal : Axis.vertical,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: isWide ? MainAxisAlignment.start : MainAxisAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () => _exportReport('PDF'),
                                icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                                label: const Text('ส่งออก PDF', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red[700],
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  elevation: 0,
                                ),
                              ),
                              const SizedBox(width: 10),
                              ElevatedButton.icon(
                                onPressed: () => _exportReport('Excel'),
                                icon: const Icon(Icons.grid_on_rounded, size: 16),
                                label: const Text('ส่งออก Excel', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green[700],
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  elevation: 0,
                                ),
                              ),
                              const SizedBox(width: 10),
                              ElevatedButton.icon(
                                onPressed: () => _exportReport('CSV'),
                                icon: const Icon(Icons.article_rounded, size: 16),
                                label: const Text('ส่งออก CSV', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue[700],
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  elevation: 0,
                                ),
                              ),
                            ],
                          ),
                          if (!isWide) const SizedBox(height: 14),
                          SizedBox(
                            width: isWide ? null : double.infinity,
                            child: ElevatedButton(
                              onPressed: _generateReport,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                elevation: 0,
                              ),
                              child: const Text('รีเฟรชรายงาน', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      );
                    },
                  )
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Report Preview content
            const Text(
              'ตารางข้อมูลรายงานพรีวิว (Report Preview)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textDarkGray),
            ),
            const SizedBox(height: 12),
            _isLoading
                ? const SizedBox(
                    height: 250,
                    child: Center(
                      child: CircularProgressIndicator(color: AppTheme.primaryColor, strokeWidth: 3),
                    ),
                  )
                : Container(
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
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _reportData.length,
                      separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFF3F4F6)),
                      itemBuilder: (context, index) {
                        final item = _reportData[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          title: Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textDarkGray)),
                          trailing: Text(
                            item['value'],
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor, fontSize: 14),
                          ),
                        );
                      },
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
