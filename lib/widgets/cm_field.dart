import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/project.dart';

/// 1~300cm를 소수 한 자리까지 받는 입력 칸.
class CmField extends StatelessWidget {
  const CmField({
    super.key,
    required this.label,
    required this.controller,
    required this.action,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final TextInputAction action;
  final VoidCallback? onSubmitted;

  /// 숫자와 소수점 한 자리까지만 받는다.
  static final _pattern = RegExp(r'^\d*\.?\d?$');
  static final _formatter = TextInputFormatter.withFunction(
    (oldValue, newValue) =>
        _pattern.hasMatch(newValue.text) ? newValue : oldValue,
  );

  static String? validate(String? value) {
    if (value == null || value.isEmpty) return '몇 cm인지 적어 주세요';
    final cm = double.tryParse(value);
    if (cm == null || cm < Project.minCm || cm > Project.maxCm) {
      return '${formatCm(Project.minCm)}~${formatCm(Project.maxCm)}cm 사이로 적어 주세요';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: action,
          inputFormatters: [_formatter],
          validator: validate,
          onFieldSubmitted: (_) => onSubmitted?.call(),
          decoration: const InputDecoration(suffixText: 'cm'),
        ),
      ],
    );
  }
}
