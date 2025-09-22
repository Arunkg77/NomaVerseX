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
  double get capacityGain => (nomaSumCapacity / omaSumCapacity - 1) * 100;
}

/// NOMA simulation model
class NomaModel {
  double ptxDB = 20; // Transmit Power in dB (SNR)
  int nt = 16; // Number of antennas (Massive MIMO)
  double dNear = 50.0; // Near user distance in meters
  double dFar = 200.0; // Far user distance in meters
  double aNear = 0.2; // Power allocation for near user
  double get aFar => 1.0 - aNear;
  double beta = 0.0; // Residual interference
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

    double rOmaNear = 0.5 * _safeLog2(1 + (p * hNear / _noisePower));
    double rOmaFar = 0.5 * _safeLog2(1 + (p * hFar / _noisePower));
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
