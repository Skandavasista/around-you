import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared presentation for User and Organization Edit Profile.
/// No API or state management lives in these widgets.
class QuickEditColors {
  const QuickEditColors(this.isDark);
  final bool isDark;

  Color get background => isDark ? Colors.black : Colors.white;
  Color get foreground => isDark ? const Color(0xFFF5F5F5) : const Color(0xFF151A17);
  Color get muted => isDark ? const Color(0xFFB5B5B5) : const Color(0xFF626B65);
  Color get surface => isDark ? const Color(0xFF1C1C1C) : const Color(0xFFF1F3F2);
  Color get divider => isDark ? const Color(0xFF303030) : const Color(0xFFE3E7E4);
  Color get accent => isDark ? const Color(0xFF82DCA3) : AppColors.secondary02;
  Color get primary => AppColors.secondary02;
  Color get verificationSurface => isDark ? const Color(0xFF142E20) : const Color(0xFFE7F4EC);
}

class QuickEditAvatar extends StatelessWidget {
  const QuickEditAvatar({
    super.key,
    required this.colors,
    required this.photoPath,
    required this.onChange,
    required this.onRemove,
  });

  final QuickEditColors colors;
  final String photoPath;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
      child: Column(
        children: [
          Semantics(
            button: true,
            label: 'Change profile photo',
            child: GestureDetector(
              onTap: onChange,
              child: SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipOval(
                        child: ColoredBox(
                          color: colors.surface,
                          child: photoPath.isEmpty
                              ? Icon(Icons.person_outline, size: 54, color: colors.muted)
                              : photoPath.contains('http')
                                  ? ImageLoader.cachedNetworkImage(photoPath, fit: BoxFit.cover)
                                  : ImageLoader.file(photoPath, fit: BoxFit.cover),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.background, width: 2),
                        ),
                        child: const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 19),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _photoAction(Icons.photo_library_outlined, 'Change Photo', onChange),
              if (photoPath.isNotEmpty)
                _photoAction(Icons.delete_outline, 'Remove Photo', onRemove),
            ],
          ),
        ],
      ),
    );
  }

  Widget _photoAction(IconData icon, String label, VoidCallback onTap) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: colors.accent, size: 18),
      label: Text(label, style: CustomTextStyle.body3M(color: colors.foreground)),
      style: TextButton.styleFrom(
        backgroundColor: colors.surface,
        foregroundColor: colors.foreground,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: const StadiumBorder(),
      ),
    );
  }
}

class QuickEditRow extends StatelessWidget {
  const QuickEditRow({
    super.key,
    required this.colors,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
    this.locked = false,
    this.error,
    this.maxLines = 2,
  });

  final QuickEditColors colors;
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool locked;
  final String? error;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: colors.background,
          child: InkWell(
            onTap: locked ? null : onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
                child: Row(
                  children: [
                    Icon(icon, color: colors.accent, size: 22),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(label, style: CustomTextStyle.body3R(color: colors.muted)),
                          const SizedBox(height: 4),
                          Text(
                            value.isEmpty ? 'Not set' : value,
                            maxLines: maxLines,
                            overflow: TextOverflow.ellipsis,
                            style: CustomTextStyle.body2M(
                              color: value.isEmpty ? colors.muted : colors.foreground,
                            ),
                          ),
                          if (error != null && error!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(error!, style: CustomTextStyle.body3R(color: Theme.of(context).colorScheme.error)),
                          ],
                        ],
                      ),
                    ),
                    if (locked || onTap != null) ...[
                      const SizedBox(width: 10),
                      Icon(
                        locked ? Icons.lock_outline : Icons.chevron_right,
                        size: 19,
                        color: colors.muted,
                        semanticLabel: locked ? 'Read only' : 'Edit',
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        Divider(height: 1, thickness: 1, indent: 38, color: colors.divider),
      ],
    );
  }
}

/// Listen to the actual controller so organization edits with unchanged Cubit
/// callbacks still immediately display the edited value.
class QuickEditControllerRow extends StatelessWidget {
  const QuickEditControllerRow({
    super.key,
    required this.colors,
    required this.controller,
    required this.icon,
    required this.label,
    this.onTap,
    this.locked = false,
    this.error,
    this.emptyText = 'Not set',
    this.maxLines = 2,
  });

  final QuickEditColors colors;
  final TextEditingController controller;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool locked;
  final String? error;
  final String emptyText;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, state, child) => QuickEditRow(
        colors: colors,
        icon: icon,
        label: label,
        value: state.text.isEmpty ? emptyText : state.text,
        onTap: onTap,
        locked: locked,
        error: error,
        maxLines: maxLines,
      ),
    );
  }
}

/// A temporary editor ensures Cancel never mutates the live profile controller.
/// Apply only changes the local form; the final Save Changes calls the existing API.
Future<void> showQuickEditText(
  BuildContext context, {
  required QuickEditColors colors,
  required String label,
  required TextEditingController controller,
  ValueChanged<String>? onChanged,
  TextInputType keyboardType = TextInputType.text,
  TextCapitalization capitalization = TextCapitalization.none,
  List<TextInputFormatter>? inputFormatters,
  int maxLines = 1,
}) async {
  final result = await showDialog<String>(
    context: context,
    builder: (_) => _QuickEditTextDialog(
      colors: colors,
      label: label,
      initialValue: controller.text,
      keyboardType: keyboardType,
      capitalization: capitalization,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
    ),
  );
  if (!context.mounted || result == null || result == controller.text) return;
  controller.value = TextEditingValue(
    text: result,
    selection: TextSelection.collapsed(offset: result.length),
  );
  onChanged?.call(result);
}

class _QuickEditTextDialog extends StatefulWidget {
  const _QuickEditTextDialog({
    required this.colors,
    required this.label,
    required this.initialValue,
    required this.keyboardType,
    required this.capitalization,
    required this.inputFormatters,
    required this.maxLines,
  });

  final QuickEditColors colors;
  final String label;
  final String initialValue;
  final TextInputType keyboardType;
  final TextCapitalization capitalization;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;

  @override
  State<_QuickEditTextDialog> createState() => _QuickEditTextDialogState();
}

class _QuickEditTextDialogState extends State<_QuickEditTextDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() => Navigator.of(context).pop(_controller.text);

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    return AlertDialog(
      backgroundColor: c.background,
      surfaceTintColor: Colors.transparent,
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(widget.label, style: CustomTextStyle.body1B(color: c.foreground)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: widget.keyboardType,
        textCapitalization: widget.capitalization,
        inputFormatters: widget.inputFormatters,
        maxLines: widget.maxLines,
        cursorColor: c.accent,
        style: CustomTextStyle.body2M(color: c.foreground),
        textInputAction: widget.maxLines == 1 ? TextInputAction.done : TextInputAction.newline,
        onSubmitted: widget.maxLines == 1 ? (_) => _apply() : null,
        decoration: InputDecoration(
          hintText: widget.label,
          hintStyle: TextStyle(color: c.muted),
          filled: true,
          fillColor: c.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: c.accent),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: c.muted),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _apply,
          style: FilledButton.styleFrom(backgroundColor: c.primary, foregroundColor: Colors.white),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

class QuickEditSaveBar extends StatelessWidget {
  const QuickEditSaveBar({
    super.key,
    required this.colors,
    required this.onSave,
    required this.disabled,
    required this.loading,
    this.status,
  });

  final QuickEditColors colors;
  final VoidCallback onSave;
  final bool disabled;
  final bool loading;
  final String? status;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.divider)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(status!, textAlign: TextAlign.center,
                    style: CustomTextStyle.body3R(color: colors.muted)),
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: disabled || loading ? null : onSave,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: colors.surface,
                  disabledForegroundColor: colors.muted,
                  minimumSize: const Size(double.infinity, 50),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: loading
                    ? SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: colors.accent),
                      )
                    : Text('Save Changes', style: CustomTextStyle.body2SemiBold(
                        color: disabled ? colors.muted : Colors.white,
                      )),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
