library multiselect;

import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:states_rebuilder/states_rebuilder.dart';

class _TheState {}

var _theState = RM.inject(() => _TheState());

class RowWrapper extends InheritedWidget {
  final dynamic data;
  final bool Function() shouldNotify;
  RowWrapper({required Widget child, this.data, required this.shouldNotify})
    : super(child: child);

  @override
  bool updateShouldNotify(covariant InheritedWidget oldWidget) {
    return true;
  }
}

class _SelectRow extends StatelessWidget {
  final Function(bool) onChange;
  final bool selected;
  final String text;

  const _SelectRow({
    Key? key,
    required this.onChange,
    required this.selected,
    required this.text,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        onChange(!selected);
        _theState.notify();
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 4.heightMultiplier),
        height: kMinInteractiveDimension,
        child: Row(
          children: [
            Checkbox(
              activeColor: AppColors.secondary01,
              value: selected,
              onChanged: (x) {
                onChange(x!);
                _theState.notify();
              },
            ),
            Expanded(
              child: Text(
                text,
                style: CustomTextStyle.body2M(color: AppColors.neutral04),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

///
/// A Dropdown multiselect menu
///
///
class DropDownMultiSelect<T> extends StatefulWidget {
  /// The options form which a user can select
  final List<T> options;

  /// Selected Values
  final List<T> selectedValues;

  /// This function is called whenever a value changes
  final Function(List<T>, int) onChanged;

  /// defines whether the field is dense
  final bool isDense;

  /// defines whether the widget is enabled;
  final bool enabled;

  /// Input decoration
  final InputDecoration? decoration;

  /// this text is shown when there is no selection
  final String? whenEmpty;

  /// a function to build custom childern
  final Widget Function(List<T> selectedValues)? childBuilder;

  /// a function to build custom menu items
  final Widget Function(T option)? menuItembuilder;

  /// a function to validate
  final String Function(T? selectedOptions)? validator;

  /// defines whether the widget is read-only
  final bool readOnly;

  /// icon shown on the right side of the field
  final Widget? icon;

  /// Textstyle for the hint
  final TextStyle? hintStyle;

  /// hint to be shown when there's nothing else to be shown
  final Widget? hint;
  final String? hintText;

  /// selectedValue separator
  final String separator;

  /// style for the selected values
  final TextStyle? selectedValuesStyle;

  final bool? isRequired;

  final String? selectAllString;

  const DropDownMultiSelect({
    Key? key,
    required this.options,
    required this.selectedValues,
    required this.onChanged,
    this.whenEmpty,
    this.icon,
    this.hint,
    this.hintStyle,
    this.childBuilder,
    this.selectedValuesStyle,
    this.menuItembuilder,
    this.isDense = true,
    this.enabled = true,
    this.decoration,
    this.validator,
    this.hintText,
    this.isRequired,
    this.readOnly = false,
    this.selectAllString,
    this.separator = ' , ',
  }) : super(key: key);

  @override
  _DropDownMultiSelectState createState() => _DropDownMultiSelectState<T>();
}

class _DropDownMultiSelectState<TState>
    extends State<DropDownMultiSelect<TState>> {
  @override
  Widget build(BuildContext context) {
    return Container(
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          DropdownButtonFormField<TState>(
            dropdownColor: AppColors.neutral09,
            icon:
                widget.icon ??
                Icon(Icons.keyboard_arrow_down_sharp, size: 20.widthMultiplier),
            validator: widget.validator,
            decoration:
                widget.decoration ??
                InputDecoration(
                  label:
                      widget.hint ??
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(widget.hintText ?? ''),
                          if (widget.isRequired == true)
                            Text(
                              '*',
                              style: CustomTextStyle.body2R()
                                  .copyWith()
                                  .copyWith(color: AppColors.semantic01),
                            ),
                        ],
                      ),
                  labelStyle: widget.hintStyle,
                  floatingLabelBehavior:
                      widget.selectedValues.isNotEmpty
                          ? FloatingLabelBehavior.always
                          : null,
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.neutral07),
                  ),
                  focusColor: AppColors.neutral07,
                  border: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.neutral07),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.neutral06),
                    borderRadius: BorderRadius.circular(8.radiusMultiplier),
                  ),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 10,
                  ),
                ),
            isDense: widget.isDense,
            menuMaxHeight: 400.heightMultiplier,
            onChanged: widget.enabled ? (x) {} : null,
            isExpanded: true,
            value: widget.selectedValues.firstOrNull,
            selectedItemBuilder: (context) {
              return widget.options
                  .map((e) => DropdownMenuItem(child: Container()))
                  .toList();
            },
            items:
                widget.options
                    .map(
                      (x) => DropdownMenuItem<TState>(
                        value: x,
                        onTap:
                            !widget.readOnly
                                ? () {
                                  if (widget.selectAllString != null &&
                                      widget.selectedValues.contains(x) &&
                                      x == widget.selectAllString) {
                                    var ns = widget.selectedValues;
                                    ns.clear();
                                    widget.onChanged(ns, ns.indexOf(x));
                                  } else if (widget.selectAllString != null &&
                                      (!widget.selectedValues.contains(x)) &&
                                      x == widget.selectAllString) {
                                    var ns = widget.options;
                                    widget.onChanged(ns, ns.indexOf(x));
                                  } else if (widget.selectedValues.contains(
                                    x,
                                  )) {
                                    var ns = widget.selectedValues;
                                    ns.remove(x);
                                    widget.onChanged(ns, ns.indexOf(x));
                                  } else {
                                    var ns = widget.selectedValues;
                                    ns.add(x);
                                    widget.onChanged(ns, ns.indexOf(x));
                                  }
                                }
                                : null,
                        child: _theState.rebuild(() {
                          return widget.menuItembuilder != null
                              ? widget.menuItembuilder!(x)
                              : _SelectRow(
                                selected: widget.selectedValues.contains(x),
                                text: x.toString(),
                                onChange: (isSelected) {
                                  if (widget.selectAllString != null &&
                                      !isSelected &&
                                      x == widget.selectAllString) {
                                    var ns = widget.selectedValues;
                                    ns.clear();
                                    widget.onChanged(ns, ns.indexOf(x));
                                  } else if (widget.selectAllString != null &&
                                      isSelected &&
                                      x == widget.selectAllString) {
                                    var ns = List<TState>.from(widget.options);
                                    widget.onChanged(ns, ns.indexOf(x));
                                  } else if (isSelected) {
                                    var ns = widget.selectedValues;
                                    ns.add(x);
                                    widget.onChanged(ns, ns.indexOf(x));
                                  } else {
                                    var ns = widget.selectedValues;
                                    ns.remove(x);
                                    widget.onChanged(ns, ns.indexOf(x));
                                  }
                                },
                              );
                        }),
                      ),
                    )
                    .toList(),
          ),
          _theState.rebuild(
            () =>
                widget.childBuilder != null
                    ? widget.childBuilder!(widget.selectedValues)
                    : Padding(
                      padding:
                          widget.decoration != null
                              ? widget.decoration!.contentPadding != null
                                  ? widget.decoration!.contentPadding!
                                  : const EdgeInsets.symmetric(horizontal: 10)
                              : const EdgeInsets.symmetric(horizontal: 20),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: Text(
                          widget.selectedValues.length > 0
                              ? widget.selectedValues
                                  .map((e) => e.toString())
                                  .reduce(
                                    (a, b) =>
                                        a.toString() + ' , ' + b.toString(),
                                  )
                              : widget.whenEmpty ?? '',
                          style: widget.selectedValuesStyle,
                        ),
                      ),
                    ),
          ),
        ],
      ),
    );
  }
}
