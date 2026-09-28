import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

class RangeSelectorDialog extends StatefulWidget {
  final String title;
  final List<int> options;
  final List<int> initialSelectedValues;
  final ValueChanged<List<int>> onSelectionChanged;

  const RangeSelectorDialog({
    Key? key,
    required this.title,
    required this.options,
    required this.initialSelectedValues,
    required this.onSelectionChanged,
  }) : super(key: key);

  @override
  State<RangeSelectorDialog> createState() => _RangeSelectorDialogState();

  static Future<void> show({
    required BuildContext context,
    required String title,
    required List<int> options,
    required List<int> selectedValues,
    required ValueChanged<List<int>> onSelectionChanged,
  }) {
    return showDialog(
      context: context,
      builder:
          (context) => RangeSelectorDialog(
            title: title,
            options: options,
            initialSelectedValues: selectedValues,
            onSelectionChanged: onSelectionChanged,
          ),
    );
  }
}

class _RangeSelectorDialogState extends State<RangeSelectorDialog> {
  late List<int> selectedValues;

  @override
  void initState() {
    super.initState();
    selectedValues = List.from(widget.initialSelectedValues);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(widget.title, textAlign: TextAlign.center),
      content: Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children:
            widget.options.map((option) {
              final isSelected = selectedValues.contains(option);
              return ChoiceChip(
                showCheckmark: false,
                label: Text(option.toString()),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      selectedValues.add(option);
                    } else {
                      selectedValues.remove(option);
                    }
                  });
                },
                selectedColor: Colors.yellow,
                backgroundColor: Colors.grey.shade200,
                labelStyle: const TextStyle(color: Colors.black),
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(16),
              );
            }).toList(),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            "Cancel",
            style: CustomTextStyle.body1M(color: AppColors.neutral01),
          ),
        ),
        24.toHorizontalSizedBox,
        TextButton(
          onPressed: () {
            selectedValues.sort();
            final finalSelectedValue = [
              selectedValues.first,
              if (selectedValues.length > 1) selectedValues.last,
            ];
            widget.onSelectionChanged(finalSelectedValue);
            Navigator.pop(context);
          },
          child: Text(
            "ok",
            style: CustomTextStyle.body1M(color: AppColors.neutral01),
          ),
        ),
      ],
    );
  }
}
