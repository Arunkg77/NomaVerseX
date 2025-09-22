import 'package:flutter/material.dart';
import 'dart:math';

class ControlSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final bool isLogarithmic;
  final String displaySuffix;

  const ControlSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    required this.onChanged,
    this.isLogarithmic = false,
    this.displaySuffix = '',
  });

  @override
  Widget build(BuildContext context) {
    String displayValue;
    // For logarithmic sliders (like antenna count), we show the actual value, not the slider's linear position.
    if (isLogarithmic) {
      displayValue = value.round().toString();
    } else {
      displayValue = value.toStringAsFixed(0);
    }

    return Row(
      children: [
        SizedBox(width: 140, child: Text(label)),
        Expanded(
          child: Slider(
            value: isLogarithmic ? log(value) / log(2) : value,
            min: isLogarithmic ? log(min) / log(2) : min,
            max: isLogarithmic ? log(max) / log(2) : max,
            divisions: divisions,
            label: displayValue,
            onChanged: (newValue) {
              if (isLogarithmic) {
                onChanged(pow(2, newValue).toDouble());
              } else {
                onChanged(newValue);
              }
            },
          ),
        ),
        SizedBox(width: 50, child: Text('$displayValue$displaySuffix')),
      ],
    );
  }
}
