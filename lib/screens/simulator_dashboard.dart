import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:math';

/// Represents the results of a single simulation run.
class SimulationResult {
  final double nomaSumCapacity;
  final double omaSumCapacity;
  final double nomaNearUserCapacity;
  final double nomaFarUserCapacity;
  final double omaNearUserCapacity;
  final double omaFarUserCapacity;

  SimulationResult({
    required this.nomaSumCapacity,
    required this.omaSumCapacity,
    required this.nomaNearUserCapacity,
    required this.nomaFarUserCapacity,
    required this.omaNearUserCapacity,
    required this.omaFarUserCapacity,
  });

  /// Calculates the percentage gain of NOMA over OMA.
  double get capacityGain =>
      omaSumCapacity > 0 ? (nomaSumCapacity / omaSumCapacity - 1) * 100 : 0;

  /// Jain's Fairness Index calculation
  double get jainsFairnessIndex {
    double sumRates = nomaNearUserCapacity + nomaFarUserCapacity;
    double sumSquares = nomaNearUserCapacity * nomaNearUserCapacity +
        nomaFarUserCapacity * nomaFarUserCapacity;
    return sumSquares > 0 ? (sumRates * sumRates) / (2 * sumSquares) : 0;
  }
}

/// Enhanced NOMA simulation model with configurable parameters
class NomaModel {
  double ptxDB = 20; // Transmit Power in dB (SNR)
  int nt = 16; // Number of antennas (Massive MIMO)
  int numUsers = 2; // Number of users
  double dNear = 50.0; // Near user distance in meters
  double dFar = 200.0; // Far user distance in meters
  double aNear = 0.2; // Power allocation for near user
  double get aFar => 1.0 - aNear;
  double beta = 0.0; // Residual interference (0 = perfect SIC, >0 = imperfect SIC)
  double pathLossExponent = 3.5;

  double get _ptxLinear => pow(10, ptxDB / 10).toDouble();
  final double _noisePower = 1.0;

  double _channelGain(double distance) {
    const scale = 1e6;
    return (1 / pow(distance, pathLossExponent).toDouble()) * scale;
  }

  double _log2(double x) => log(x) / log(2);
  double _safeLog2(double x) => x <= 0 ? 0.0 : _log2(x);

  SimulationResult calculateCapacity() {
    double p = _ptxLinear;
    double hNear = _channelGain(dNear) * nt;
    double hFar = _channelGain(dFar) * nt;

    // NOMA Calculations
    double sinrNomaFar = (aFar * p * hFar) / (aNear * p * hFar + _noisePower);
    double rNomaFar = _safeLog2(1 + sinrNomaFar);

    double residualInterference = beta * aFar * p * hNear;
    double sinrNomaNear =
        (aNear * p * hNear) / (residualInterference + _noisePower);
    double rNomaNear = _safeLog2(1 + sinrNomaNear);

    double rSumNoma = rNomaNear + rNomaFar;

    // OMA Calculations (TDMA with equal time allocation)
    double timeAllocation = 1.0 / numUsers;
    double rOmaNear =
        timeAllocation * _safeLog2(1 + (p * hNear / _noisePower));
    double rOmaFar = timeAllocation * _safeLog2(1 + (p * hFar / _noisePower));
    double rSumOma = rOmaNear + rOmaFar;

    return SimulationResult(
      nomaSumCapacity: rSumNoma,
      omaSumCapacity: rSumOma,
      nomaNearUserCapacity: rNomaNear,
      nomaFarUserCapacity: rNomaFar,
      omaNearUserCapacity: rOmaNear,
      omaFarUserCapacity: rOmaFar,
    );
  }

  List<Map<String, dynamic>> generateSnrVsCapacityData() {
    List<Map<String, dynamic>> data = [];
    double originalPtx = ptxDB;

    for (double currentSnr = 0; currentSnr <= 30; currentSnr += 2) {
      ptxDB = currentSnr;
      final result = calculateCapacity();
      data.add({
        'snr': currentSnr,
        'noma_sum': result.nomaSumCapacity,
        'oma_sum': result.omaSumCapacity,
      });
    }

    ptxDB = originalPtx;
    return data;
  }
}

// Enum to define the types of charts available
enum ChartType {
  line,
  bar,
  area,
  scatter,
  pie,
  doughnut,
  radar,
}

class InteractiveSimulatorDashboard extends StatefulWidget {
  const InteractiveSimulatorDashboard({super.key});

  @override
  State<InteractiveSimulatorDashboard> createState() =>
      _InteractiveSimulatorDashboardState();
}

class _InteractiveSimulatorDashboardState
    extends State<InteractiveSimulatorDashboard> {
  final NomaModel model = NomaModel();
  late SimulationResult result;
  late List<Map<String, dynamic>> snrData;

  // State for the selected chart type
  ChartType _selectedChartType = ChartType.line;

  // Power allocation strategies
  final Map<String, double> powerStrategies = {
    'High Fairness (80/20)': 0.8,
    'Balanced (60/40)': 0.6,
    'Near Favored (40/60)': 0.4,
    'Extreme (90/10)': 0.9,
  };

  String selectedPowerStrategy = 'High Fairness (80/20)';
  bool imperfectSIC = false;

  // Map to hold chart display names and icons
  final Map<ChartType, (String, IconData)> chartOptions = {
    ChartType.line: ('Line', Icons.show_chart),
    ChartType.bar: ('Bar', Icons.bar_chart),
    ChartType.area: ('Area', Icons.area_chart),
    ChartType.scatter: ('Scatter', Icons.scatter_plot),
    ChartType.pie: ('Pie', Icons.pie_chart),
    ChartType.doughnut: ('Doughnut', Icons.donut_large),
    ChartType.radar: ('Radar', Icons.radar),
  };

  @override
  void initState() {
    super.initState();
    _updateSimulation();
  }

  void _updateSimulation() {
    setState(() {
      model.aNear = powerStrategies[selectedPowerStrategy]!;
      model.beta = imperfectSIC ? 0.1 : 0.0;
      result = model.calculateCapacity();
      snrData = model.generateSnrVsCapacityData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📡 NOMA vs OMA Simulator'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCapacityComparisonChart(),
            const SizedBox(height: 8),
            _buildControlsSection(),
            const SizedBox(height: 30),
            _buildPerUserBarsChart(),
            const SizedBox(height: 30),
            _buildMetricsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '🎛️ Simulation Controls',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildSmallStepperControl(
                    '📡 SNR (dB)',
                    model.ptxDB,
                    min: 0, max: 30, step: 1,
                    onChanged: (value) {
                      model.ptxDB = value;
                      _updateSimulation();
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildSmallDiscreteStepperControl(
                    '📶 Antennas',
                    model.nt.toDouble(),
                    options: [4, 8, 16, 32, 64],
                    onChanged: (value) {
                      model.nt = value.toInt();
                      _updateSimulation();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildSmallStepperControl(
                    '👥 Users',
                    model.numUsers.toDouble(),
                    min: 2, max: 8, step: 1, isInteger: true,
                    onChanged: (value) {
                      model.numUsers = value.toInt();
                      _updateSimulation();
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildSmallStepperControl(
                    '📏 Far User (m)',
                    model.dFar,
                    min: 100, max: 500, step: 20,
                    onChanged: (value) {
                      model.dFar = value;
                      _updateSimulation();
                    },
                  ),
                ),
              ],
            ),
            _buildPowerStrategyDropdown(),
            _buildSICToggle(),
          ],
        ),
      ),
    );
  }

  Widget _buildSmallStepperControl(
      String label, double value,
      {required double min, required double max, required double step, bool isInteger = false, required Function(double) onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ${isInteger ? value.toInt() : value.toStringAsFixed(0)}',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: value,
                min: min, max: max,
                divisions: isInteger ? (max - min) ~/ step : null,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSmallDiscreteStepperControl(
      String label, double value,
      {required List<int> options, required Function(double) onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ${value.toInt()}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: value,
                min: options.first.toDouble(),
                max: options.last.toDouble(),
                divisions: options.length - 1,
                label: value.toInt().toString(),
                onChanged: (newValue) {
                  // Snap to the closest option
                  int closest = options.reduce((a, b) => (a - newValue).abs() < (b - newValue).abs() ? a : b);
                  onChanged(closest.toDouble());
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPowerStrategyDropdown() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: DropdownButtonFormField<String>(
        value: selectedPowerStrategy,
        items: powerStrategies.keys.map((strategy) {
          return DropdownMenuItem(value: strategy, child: Text(strategy));
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            selectedPowerStrategy = value;
            _updateSimulation();
          }
        },
        decoration: InputDecoration(
          labelText: '⚡ Power Allocation',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      ),
    );
  }

  Widget _buildSICToggle() {
    return SwitchListTile(
      title: const Text('🔄 Imperfect SIC', style: TextStyle(fontWeight: FontWeight.w500)),
      value: imperfectSIC,
      onChanged: (value) {
        imperfectSIC = value;
        _updateSimulation();
      },
      activeColor: Colors.orange,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildMetricsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('📊 Key Performance Metrics', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _buildMetricCard("Total NOMA Rate", result.nomaSumCapacity, "bps/Hz", Colors.blue)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard("Total OMA Rate", result.omaSumCapacity, "bps/Hz", Colors.red)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _buildMetricCard("NOMA Gain", result.capacityGain, "%", Colors.green)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard("Jain's Fairness", result.jainsFairnessIndex, "", Colors.purple)),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String label, double value, String unit, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 4),
          Text('${value.toStringAsFixed(2)} $unit', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
        ],
      ),
    );
  }

  /// Builds the main chart card with a dropdown type selector.
  Widget _buildCapacityComparisonChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fixed: Use Flexible and allow wrapping for the row
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('📈 Capacity Analysis', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8), // Add some spacing
                Container(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: DropdownButton<ChartType>(
                    value: _selectedChartType,
                    isExpanded: true,
                    items: chartOptions.entries.map((entry) {
                      return DropdownMenuItem<ChartType>(
                        value: entry.key,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(entry.value.$2, size: 18),
                            const SizedBox(width: 6),
                            Flexible(child: Text(entry.value.$1, overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      if (newValue != null) {
                        setState(() => _selectedChartType = newValue);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 300,
              child: _buildChartWidget(), // Delegate to a builder function
            ),
            const SizedBox(height: 10),
            // Don't show legend for pie/doughnut/radar charts
            if (_selectedChartType != ChartType.pie && _selectedChartType != ChartType.doughnut && _selectedChartType != ChartType.radar)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem('NOMA', Colors.blue),
                  const SizedBox(width: 30),
                  _buildLegendItem('OMA', Colors.red),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// Main chart builder that uses a switch statement.
  Widget _buildChartWidget() {
    switch (_selectedChartType) {
      case ChartType.line:
        return _buildLineChartWidget();
      case ChartType.bar:
        return _buildBarChartWidget();
      case ChartType.area:
        return _buildAreaChartWidget();
      case ChartType.scatter:
        return _buildScatterPlotWidget();
      case ChartType.pie:
        return _buildPieChartWidget(isDoughnut: false);
      case ChartType.doughnut:
        return _buildPieChartWidget(isDoughnut: true);
      case ChartType.radar:
        return _buildRadarChartWidget();
    }
  }

  // --- Chart Building Functions ---

  FlTitlesData _getCommonTitlesData() {
    return FlTitlesData(
      leftTitles: AxisTitles(
        sideTitles: SideTitles(showTitles: true, reservedSize: 50, getTitlesWidget: (v, m) => Text(v.toStringAsFixed(1), style: const TextStyle(fontSize: 12))),
        axisNameWidget: const Text('Capacity (bps/Hz)', style: TextStyle(fontSize: 14)),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, m) => Text('${v.toInt()}dB', style: const TextStyle(fontSize: 12))),
        axisNameWidget: const Text('SNR (dB)', style: TextStyle(fontSize: 14)),
      ),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    );
  }

  Widget _buildLineChartWidget() {
    return LineChart(
      LineChartData(
        titlesData: _getCommonTitlesData(),
        borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey.shade300)),
        gridData: FlGridData(show: true),
        lineBarsData: [
          LineChartBarData(spots: snrData.map((e) => FlSpot(e['snr'], e['noma_sum'])).toList(), isCurved: true, color: Colors.blue, barWidth: 3, dotData: FlDotData(show: false)),
          LineChartBarData(spots: snrData.map((e) => FlSpot(e['snr'], e['oma_sum'])).toList(), isCurved: true, color: Colors.red, barWidth: 3, dotData: FlDotData(show: false)),
        ],
      ),
    );
  }

  Widget _buildAreaChartWidget() {
    return LineChart(
      LineChartData(
        titlesData: _getCommonTitlesData(),
        borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey.shade300)),
        gridData: FlGridData(show: true),
        lineBarsData: [
          LineChartBarData(spots: snrData.map((e) => FlSpot(e['snr'], e['noma_sum'])).toList(), isCurved: true, color: Colors.blue, barWidth: 2, dotData: FlDotData(show: false), belowBarData: BarAreaData(show: true, color: Colors.blue.withOpacity(0.3))),
          LineChartBarData(spots: snrData.map((e) => FlSpot(e['snr'], e['oma_sum'])).toList(), isCurved: true, color: Colors.red, barWidth: 2, dotData: FlDotData(show: false), belowBarData: BarAreaData(show: true, color: Colors.red.withOpacity(0.3))),
        ],
      ),
    );
  }

  Widget _buildBarChartWidget() {
    return BarChart(
      BarChartData(
        titlesData: _getCommonTitlesData(),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(show: true, drawVerticalLine: false),
        barGroups: snrData.map((data) {
          return BarChartGroupData(
            x: data['snr'].toInt(),
            barRods: [
              BarChartRodData(toY: data['noma_sum'], color: Colors.blue, width: 4),
              BarChartRodData(toY: data['oma_sum'], color: Colors.red, width: 4),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildScatterPlotWidget() {
    final spots = snrData
        .map((e) => ScatterSpot(
      (e['snr'] as num).toDouble(),
      (e['noma_sum'] as num).toDouble(),
    ))
        .toList();

    return ScatterChart(
      ScatterChartData(
        minX: 0,
        maxX: 30,
        minY: 0,
        maxY: 100,
        gridData: FlGridData(show: true),
        titlesData: FlTitlesData(show: true),
        scatterTouchData: ScatterTouchData(enabled: true),
        scatterSpots: spots,
      ),
    );
  }

  Widget _buildPieChartWidget({required bool isDoughnut}) {
    final total = result.nomaSumCapacity + result.omaSumCapacity;
    if (total == 0) return const Center(child: Text("Not enough data to display chart."));
    return PieChart(
      PieChartData(
        sections: [
          PieChartSectionData(
            value: result.nomaSumCapacity,
            title: '${(result.nomaSumCapacity / total * 100).toStringAsFixed(1)}%',
            color: Colors.blue,
            radius: 80,
            titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          PieChartSectionData(
            value: result.omaSumCapacity,
            title: '${(result.omaSumCapacity / total * 100).toStringAsFixed(1)}%',
            color: Colors.red,
            radius: 80,
            titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ],
        centerSpaceRadius: isDoughnut ? 40 : 0,
        sectionsSpace: 2,
      ),
    );
  }

  // Fixed: Radar chart with 3 data points minimum
  Widget _buildRadarChartWidget() {
    // Add a third metric to satisfy the minimum requirement
    double nomaEfficiency = result.nomaSumCapacity / (result.nomaNearUserCapacity + result.nomaFarUserCapacity + 0.1);
    double omaEfficiency = result.omaSumCapacity / (result.omaNearUserCapacity + result.omaFarUserCapacity + 0.1);

    return RadarChart(
      RadarChartData(
        dataSets: [
          RadarDataSet(
            dataEntries: [
              RadarEntry(value: result.nomaNearUserCapacity),
              RadarEntry(value: result.nomaFarUserCapacity),
              RadarEntry(value: nomaEfficiency * 10), // Scale for visibility
            ],
            borderColor: Colors.blue,
            fillColor: Colors.blue.withOpacity(0.4),
          ),
          RadarDataSet(
            dataEntries: [
              RadarEntry(value: result.omaNearUserCapacity),
              RadarEntry(value: result.omaFarUserCapacity),
              RadarEntry(value: omaEfficiency * 10), // Scale for visibility
            ],
            borderColor: Colors.red,
            fillColor: Colors.red.withOpacity(0.4),
          ),
        ],
        titleTextStyle: const TextStyle(color: Colors.black, fontSize: 12),
        getTitle: (index, angle) {
          switch (index) {
            case 0: return const RadarChartTitle(text: 'Near');
            case 1: return const RadarChartTitle(text: 'Far');
            case 2: return const RadarChartTitle(text: 'Efficiency');
            default: return const RadarChartTitle(text: '');
          }
        },
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 16, height: 16, color: color),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 14)),
      ],
    );
  }

  Widget _buildPerUserBarsChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('👥 Per-User Data Rates', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            SizedBox(
              height: 300,
              child: BarChart(
                BarChartData(
                  maxY: [result.nomaNearUserCapacity, result.nomaFarUserCapacity, result.omaNearUserCapacity, result.omaFarUserCapacity].reduce(max) * 1.2,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, getTitlesWidget: (v, m) => Text(v.toStringAsFixed(1)))),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          const style = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);
                          Widget text;
                          switch (value.toInt()) {
                            case 0: text = const Text('NOMA\nNear', style: style, textAlign: TextAlign.center); break;
                            case 1: text = const Text('NOMA\nFar', style: style, textAlign: TextAlign.center); break;
                            case 2: text = const Text('OMA\nNear', style: style, textAlign: TextAlign.center); break;
                            case 3: text = const Text('OMA\nFar', style: style, textAlign: TextAlign.center); break;
                            default: text = const Text(''); break;
                          }
                          return SideTitleWidget(axisSide: meta.axisSide, child: text);
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(show: true, drawVerticalLine: false),
                  barGroups: [
                    BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: result.nomaNearUserCapacity, color: Colors.blue.shade600, width: 35)]),
                    BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: result.nomaFarUserCapacity, color: Colors.blue.shade300, width: 35)]),
                    BarChartGroupData(x: 2, barRods: [BarChartRodData(toY: result.omaNearUserCapacity, color: Colors.red.shade600, width: 35)]),
                    BarChartGroupData(x: 3, barRods: [BarChartRodData(toY: result.omaFarUserCapacity, color: Colors.red.shade300, width: 35)]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}