import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/preferences_service.dart';

class VelocityChartScreen extends StatelessWidget {
  final int averageVelocity;

  const VelocityChartScreen({super.key, required this.averageVelocity});

  @override
  Widget build(BuildContext context) {
    final Color primaryBg = const Color(0xFF0D1117);
    final Color cardBg = const Color(0xFF161B22);
    final Color accentColor = const Color(0xFF00E5FF);

    // --- FETCH REAL DATA ---
    final history = PreferencesService.velocityHistory;
    final now = DateTime.now();

    List<FlSpot> chartData = [];
    List<String> dayLabels = [];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    double maxGraphHeight =
        10.0; // A safe minimum height so it doesn't flatten out

    // Loop backwards to build the last 7 days securely
    for (int i = 0; i < 7; i++) {
      // 6 is today, 5 is yesterday, etc.
      DateTime d = now.subtract(Duration(days: 6 - i));
      String dateStr = d.toIso8601String().substring(0, 10);

      // Pull actual elements created, default strictly to ZERO if none found
      int count = history[dateStr] ?? 0;

      if (count > maxGraphHeight) maxGraphHeight = count.toDouble();

      chartData.add(FlSpot(i.toDouble(), count.toDouble()));
      dayLabels.add(
        days[d.weekday - 1],
      ); // Arrays are 0-indexed, weekdays are 1-7
    }

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: primaryBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Productivity Trend",
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Workspace Average",
              style: GoogleFonts.inter(
                color: Colors.white54,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "$averageVelocity",
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: Text(
                    "elements / day",
                    style: GoogleFonts.inter(
                      color: accentColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),

            // --- THE CHART ---
            Expanded(
              child: Container(
                padding: const EdgeInsets.only(
                  top: 32,
                  right: 24,
                  left: 12,
                  bottom: 16,
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white12),
                ),
                child: LineChart(
                  LineChartData(
                    maxY:
                        maxGraphHeight *
                        1.2, // Gives the chart nice breathing room at the top
                    minY: 0,
                    gridData: const FlGridData(show: false),
                    titlesData: FlTitlesData(
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30,
                          interval:
                              1, // <--- CRITICAL FIX: Stops the double-printing bug
                          getTitlesWidget: (value, meta) {
                            int index = value.toInt();
                            if (index >= 0 && index < dayLabels.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  dayLabels[index],
                                  style: GoogleFonts.inter(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                              );
                            }
                            return const Text('');
                          },
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipItems: (touchedSpots) {
                          return touchedSpots.map((spot) {
                            return LineTooltipItem(
                              "${spot.y.toInt()} elements",
                              GoogleFonts.inter(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          }).toList();
                        },
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: chartData,
                        isCurved: true,
                        color: accentColor,
                        barWidth: 4,
                        isStrokeCapRound: true,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, percent, barData, index) =>
                              FlDotCirclePainter(
                                radius: 4,
                                color: primaryBg,
                                strokeWidth: 2,
                                strokeColor: accentColor,
                              ),
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          color: accentColor.withOpacity(0.15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
            Center(
              child: Text(
                "Keep creating to build your momentum.",
                style: GoogleFonts.inter(color: Colors.white54, fontSize: 14),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
