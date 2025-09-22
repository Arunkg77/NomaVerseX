import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:math';

// Enhanced NOMA simulation model (same as in interactive dashboard)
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

  double get capacityGain => omaSumCapacity > 0 ? (nomaSumCapacity / omaSumCapacity - 1) * 100 : 0;

  double get jainsFairnessIndex {
    double sumRates = nomaNearUserCapacity + nomaFarUserCapacity;
    double sumSquares = nomaNearUserCapacity * nomaNearUserCapacity + nomaFarUserCapacity * nomaFarUserCapacity;
    return sumSquares > 0 ? (sumRates * sumRates) / (2 * sumSquares) : 0;
  }
}

class NomaModel {
  double ptxDB = 20;
  int nt = 16;
  int numUsers = 2;
  double dNear = 50.0;
  double dFar = 200.0;
  double aNear = 0.2;
  double get aFar => 1.0 - aNear;
  double beta = 0.0;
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

    double sinrNomaFar = (aFar * p * hFar) / (aNear * p * hFar + _noisePower);
    double rNomaFar = _safeLog2(1 + sinrNomaFar);

    double residualInterference = beta * aFar * p * hNear;
    double sinrNomaNear = (aNear * p * hNear) / (residualInterference + _noisePower);
    double rNomaNear = _safeLog2(1 + sinrNomaNear);

    double rSumNoma = rNomaNear + rNomaFar;

    double timeAllocation = 1.0 / numUsers;
    double rOmaNear = timeAllocation * _safeLog2(1 + (p * hNear / _noisePower));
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
}

class Scenario {
  final String name;
  final String description;
  final double pathLossExponent;
  final IconData icon;
  final Color color;
  final List<String> characteristics;

  Scenario({
    required this.name,
    required this.description,
    required this.pathLossExponent,
    required this.icon,
    required this.color,
    required this.characteristics,
  });
}

class ScenarioExplorer extends StatefulWidget {
  const ScenarioExplorer({super.key});

  @override
  State<ScenarioExplorer> createState() => _ScenarioExplorerState();
}

class _ScenarioExplorerState extends State<ScenarioExplorer> with TickerProviderStateMixin {
  final NomaModel _nomaModel = NomaModel();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final List<Scenario> _scenarios = [
    Scenario(
      name: "LOS (Open Field)",
      description: "Line-of-sight communication with minimal obstacles",
      pathLossExponent: 2.0,
      icon: Icons.wb_sunny,
      color: Colors.green,
      characteristics: ["Clear signal path", "Minimal interference", "Best performance"],
    ),
    Scenario(
      name: "Urban Macro",
      description: "Typical city environment with moderate obstacles",
      pathLossExponent: 3.0,
      icon: Icons.location_city,
      color: Colors.blue,
      characteristics: ["Moderate obstacles", "Balanced coverage", "Real-world typical"],
    ),
    Scenario(
      name: "Dense Urban",
      description: "High-density city with many buildings and obstacles",
      pathLossExponent: 3.5,
      icon: Icons.business,
      color: Colors.orange,
      characteristics: ["High interference", "Many obstacles", "Challenging conditions"],
    ),
    Scenario(
      name: "NLOS (Indoors)",
      description: "Indoor environment with walls and significant attenuation",
      pathLossExponent: 4.0,
      icon: Icons.home_work,
      color: Colors.red,
      characteristics: ["Severe attenuation", "Multiple walls", "Worst conditions"],
    ),
  ];

  Scenario? _selectedScenario;
  SimulationResult? _result;
  List<SimulationResult> _comparisonResults = [];

  @override
  void initState() {
    super.initState();
    _selectedScenario = _scenarios[1]; // Default to Urban Macro
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _runSimulation();
    _runAllComparisons();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _runSimulation() {
    if (_selectedScenario == null) return;
    setState(() {
      _nomaModel.pathLossExponent = _selectedScenario!.pathLossExponent;
      _result = _nomaModel.calculateCapacity();
    });
    _animationController.forward(from: 0.0);
  }

  void _runAllComparisons() {
    _comparisonResults.clear();
    for (var scenario in _scenarios) {
      _nomaModel.pathLossExponent = scenario.pathLossExponent;
      _comparisonResults.add(_nomaModel.calculateCapacity());
    }
    // Reset to selected scenario
    if (_selectedScenario != null) {
      _nomaModel.pathLossExponent = _selectedScenario!.pathLossExponent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🌍 Scenario Explorer'),
        backgroundColor: Colors.teal.shade600,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Information
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '📡 Environment Impact on NOMA Performance',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.teal.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Compare how different environments affect NOMA vs. OMA performance. The Path Loss Exponent determines how quickly signals fade with distance.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Scenario Selection
            Text(
              '🎯 Select Environment',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // Enhanced Scenario Cards
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _scenarios.length,
                itemBuilder: (context, index) {
                  final scenario = _scenarios[index];
                  final isSelected = _selectedScenario == scenario;

                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedScenario = scenario;
                          _runSimulation();
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 160,
                        decoration: BoxDecoration(
                          color: isSelected ? scenario.color.withOpacity(0.2) : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? scenario.color : Colors.grey.shade300,
                            width: isSelected ? 3 : 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(scenario.icon,
                                  size: 32,
                                  color: isSelected ? scenario.color : Colors.grey.shade600),
                              const SizedBox(height: 8),
                              Text(
                                scenario.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? scenario.color : Colors.grey.shade800,
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              Text(
                                'α = ${scenario.pathLossExponent}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            if (_selectedScenario != null) ...[
              // Selected Scenario Details
              Card(
                color: _selectedScenario!.color.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(_selectedScenario!.icon, color: _selectedScenario!.color, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            _selectedScenario!.name,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: _selectedScenario!.color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(_selectedScenario!.description),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: _selectedScenario!.characteristics.map((char) =>
                            Chip(
                              label: Text(char, style: const TextStyle(fontSize: 12)),
                              backgroundColor: _selectedScenario!.color.withOpacity(0.2),
                              side: BorderSide(color: _selectedScenario!.color),
                            ),
                        ).toList(),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],

            // Performance Comparison Chart
            if (_result != null)
              FadeTransition(
                opacity: _fadeAnimation,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '📊 Performance Comparison',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),

                        // Key Metrics Row
                        Row(
                          children: [
                            Expanded(
                              child: _buildMetricCard(
                                'NOMA Gain',
                                '${_result!.capacityGain.toStringAsFixed(1)}%',
                                _result!.capacityGain >= 0 ? Colors.green : Colors.red,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildMetricCard(
                                'Fairness Index',
                                _result!.jainsFairnessIndex.toStringAsFixed(3),
                                Colors.purple,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Bar Chart
                        SizedBox(
                          height: 300,
                          child: BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceAround,
                              maxY: (max(_result!.nomaSumCapacity, _result!.omaSumCapacity) * 1.3),
                              barTouchData: BarTouchData(
                                enabled: true,
                                touchTooltipData: BarTouchTooltipData(
                                  tooltipBgColor: Colors.blueGrey,
                                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                    String type = group.x == 0 ? 'NOMA' : 'OMA';
                                    return BarTooltipItem(
                                      '$type\n${rod.toY.toStringAsFixed(2)} bps/Hz',
                                      const TextStyle(color: Colors.white),
                                    );
                                  },
                                ),
                              ),
                              titlesData: FlTitlesData(
                                show: true,
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (double value, TitleMeta meta) {
                                      const style = TextStyle(fontWeight: FontWeight.bold, fontSize: 14);
                                      Widget text;
                                      switch (value.toInt()) {
                                        case 0:
                                          text = const Text('NOMA', style: style);
                                          break;
                                        case 1:
                                          text = const Text('OMA', style: style);
                                          break;
                                        default:
                                          text = const Text('', style: style);
                                          break;
                                      }
                                      return SideTitleWidget(axisSide: meta.axisSide, child: text);
                                    },
                                    reservedSize: 32,
                                  ),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 50,
                                    getTitlesWidget: (value, meta) => Text(
                                      value.toStringAsFixed(1),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  axisNameWidget: const Text('Capacity (bps/Hz)', style: TextStyle(fontSize: 12)),
                                ),
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              ),
                              borderData: FlBorderData(show: false),
                              gridData: FlGridData(show: true, drawVerticalLine: false),
                              barGroups: [
                                _makeBarGroup(0, _result!.nomaSumCapacity, Colors.blue.shade600),
                                _makeBarGroup(1, _result!.omaSumCapacity, Colors.red.shade600),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 24),

            // All Scenarios Comparison
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🔬 Cross-Environment Analysis',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 300,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: _comparisonResults.isNotEmpty
                              ? _comparisonResults.map((r) => max(r.nomaSumCapacity, r.omaSumCapacity)).reduce(max) * 1.2
                              : 10,
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              tooltipBgColor: Colors.black87,
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                String scenario = _scenarios[group.x.toInt()].name;
                                String type = rodIndex == 0 ? 'NOMA' : 'OMA';
                                return BarTooltipItem(
                                  '$scenario\n$type: ${rod.toY.toStringAsFixed(2)} bps/Hz',
                                  const TextStyle(color: Colors.white),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (double value, TitleMeta meta) {
                                  if (value.toInt() < _scenarios.length) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        _scenarios[value.toInt()].name,
                                        style: const TextStyle(fontSize: 10),
                                        textAlign: TextAlign.center,
                                      ),
                                    );
                                  }
                                  return const Text('');
                                },
                                reservedSize: 40,
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 50,
                                getTitlesWidget: (value, meta) => Text(
                                  value.toStringAsFixed(1),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              axisNameWidget: const Text('Capacity (bps/Hz)', style: TextStyle(fontSize: 12)),
                            ),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          ),
                          borderData: FlBorderData(show: false),
                          gridData: FlGridData(show: true, drawVerticalLine: false),
                          barGroups: _comparisonResults.asMap().entries.map((entry) {
                            int index = entry.key;
                            SimulationResult result = entry.value;
                            return BarChartGroupData(
                              x: index,
                              barRods: [
                                BarChartRodData(
                                  toY: result.nomaSumCapacity,
                                  color: Colors.blue.shade600,
                                  width: 16,
                                ),
                                BarChartRodData(
                                  toY: result.omaSumCapacity,
                                  color: Colors.red.shade600,
                                  width: 16,
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildLegendItem('NOMA', Colors.blue.shade600),
                        const SizedBox(width: 30),
                        _buildLegendItem('OMA', Colors.red.shade600),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.black54),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black54
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          color: color,
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 14)),
      ],
    );
  }

  BarChartGroupData _makeBarGroup(int x, double y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: color,
          width: 40,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(6),
            topRight: Radius.circular(6),
          ),
        ),
      ],
    );
  }
}