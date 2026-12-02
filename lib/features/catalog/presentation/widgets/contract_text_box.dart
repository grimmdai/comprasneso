import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class ContractTextBox extends StatefulWidget {
  final String contractText;
  final bool isLoading;

  const ContractTextBox({
    super.key,
    required this.contractText,
    required this.isLoading,
  });

  @override
  State<ContractTextBox> createState() => _ContractTextBoxState();
}

class _ContractTextBoxState extends State<ContractTextBox> {
  final ScrollController _boxScrollController = ScrollController();

  @override
  void dispose() {
    _boxScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 270,
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: widget.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: NesoColors.primary),
            )
          : Scrollbar(
              controller: _boxScrollController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _boxScrollController,
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  widget.contractText,
                  style: const TextStyle(
                    color: NesoColors.textLight,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
            ),
    );
  }
}
