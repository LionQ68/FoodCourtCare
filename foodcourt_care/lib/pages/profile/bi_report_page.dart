import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../theme/app_theme.dart';

class BiReportPage extends StatelessWidget {
  const BiReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textDarkGray),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'รายงานการใช้จ่ายและสุขภาพ (My BI & Health)',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Spending Trends (Line Chart)
            const Text(
              'ยอดใช้จ่ายสะสม (Personal Spending)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textDarkGray),
            ),
            const SizedBox(height: 12),
            _buildSpendingChartCard(),
            const SizedBox(height: 24),

            // Calories & Health Trends (Bar Chart)
            const Text(
              'ปริมาณแคลอรีที่ได้รับรายวัน (Calories Intake)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textDarkGray),
            ),
            const SizedBox(height: 12),
            _buildCaloriesChartCard(),
            const SizedBox(height: 24),

            // Favorite Categories Distribution (Pie Chart)
            const Text(
              'สัดส่วนหมวดหมู่อาหารโปรด (Favorite Food Groups)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textDarkGray),
            ),
            const SizedBox(height: 12),
            _buildFavoritesPieCard(),
            const SizedBox(height: 24),

            // BMI History
            const Text(
              'ประวัติดัชนีมวลกาย (BMI Progress)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textDarkGray),
            ),
            const SizedBox(height: 12),
            _buildBmiHistoryCard(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSpendingChartCard() {
    return Container(
      height: 220,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.softShadow,
      ),
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: const [
                FlSpot(0, 150),
                FlSpot(1, 320),
                FlSpot(2, 280),
                FlSpot(3, 490),
                FlSpot(4, 520),
                FlSpot(5, 680),
              ],
              isCurved: true,
              color: AppTheme.primaryColor,
              barWidth: 4,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: AppTheme.primaryColor.withValues(alpha: 0.15),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCaloriesChartCard() {
    return Container(
      height: 220,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.softShadow,
      ),
      child: BarChart(
        BarChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: [
            BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: 1800, color: Colors.teal, width: 14, borderRadius: BorderRadius.circular(6))]),
            BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: 2100, color: Colors.teal, width: 14, borderRadius: BorderRadius.circular(6))]),
            BarChartGroupData(x: 2, barRods: [BarChartRodData(toY: 1650, color: Colors.teal, width: 14, borderRadius: BorderRadius.circular(6))]),
            BarChartGroupData(x: 3, barRods: [BarChartRodData(toY: 1950, color: Colors.teal, width: 14, borderRadius: BorderRadius.circular(6))]),
            BarChartGroupData(x: 4, barRods: [BarChartRodData(toY: 2200, color: Colors.teal, width: 14, borderRadius: BorderRadius.circular(6))]),
            BarChartGroupData(x: 5, barRods: [BarChartRodData(toY: 1850, color: Colors.teal, width: 14, borderRadius: BorderRadius.circular(6))]),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoritesPieCard() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.softShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: PieChart(
              PieChartData(
                sectionsSpace: 4,
                centerSpaceRadius: 30,
                sections: [
                  PieChartSectionData(value: 40, color: Colors.teal, radius: 25, title: '40%', titleStyle: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  PieChartSectionData(value: 30, color: Colors.amber, radius: 25, title: '30%', titleStyle: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  PieChartSectionData(value: 20, color: Colors.blue, radius: 25, title: '20%', titleStyle: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  PieChartSectionData(value: 10, color: Colors.pink, radius: 25, title: '10%', titleStyle: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LegendRow('อาหารคลีน / สุขภาพ', Colors.teal),
              SizedBox(height: 6),
              _LegendRow('ของทอด / ฟาสต์ฟู้ด', Colors.amber),
              SizedBox(height: 6),
              _LegendRow('เครื่องดื่มหวานน้อย', Colors.blue),
              SizedBox(height: 6),
              _LegendRow('ของหวาน / เบเกอรี', Colors.pink),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBmiHistoryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.softShadow,
      ),
      child: const Column(
        children: [
          _BmiRow('สัปดาห์นี้', '22.4 (ปกติ)', Colors.green),
          Divider(height: 20),
          _BmiRow('สัปดาห์ที่แล้ว', '22.8 (ปกติ)', Colors.green),
          Divider(height: 20),
          _BmiRow('2 สัปดาห์ก่อน', '23.5 (น้ำหนักเกินเกณฑ์)', Colors.orange),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final String text;
  final Color color;

  const _LegendRow(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(fontSize: 11, color: AppTheme.textMediumGray, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _BmiRow extends StatelessWidget {
  final String label;
  final String val;
  final Color color;

  const _BmiRow(this.label, this.val, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textMediumGray)),
        Text(val, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}
