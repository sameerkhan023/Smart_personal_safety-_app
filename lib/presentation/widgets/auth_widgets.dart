import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Colors used by the login and signup screens (match the approved mockups).
class AuthColors {
  AuthColors._();

  static const Color bg = Color(0xFFF5F6FA);
  static const Color ink = Color(0xFF161B33);
  static const Color ink2 = Color(0xFF667085);
  static const Color line = Color(0xFFE4E7EE);
  static const Color hint = Color(0xFF9AA1B2);
  static const Color icon = Color(0xFF8A91A5);
  static const Color red = Color(0xFFE5383B);
}

/// Red rounded-square app logo shown on the login screen.
class AuthLogoBadge extends StatelessWidget {
  const AuthLogoBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AuthColors.red,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(Icons.shield_outlined, color: Colors.white, size: 28),
    );
  }
}

/// Round white back button.
class AuthBackButton extends StatelessWidget {
  const AuthBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Back',
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(
          side: BorderSide(color: AuthColors.line),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => Navigator.maybePop(context),
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              Icons.chevron_left_rounded,
              size: 28,
              color: AuthColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// Screen heading with a short supporting line.
class AuthHeading extends StatelessWidget {
  const AuthHeading({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 30,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            color: AuthColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 15,
            height: 1.45,
            color: AuthColors.ink2,
          ),
        ),
      ],
    );
  }
}

/// Labelled text field. Pass [obscure] to get a show/hide password toggle.
class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.icon,
    this.hint,
    this.keyboardType,
    this.obscure = false,
    this.validator,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.inputFormatters,
    this.onSubmitted,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;
  final String? hint;
  final TextInputType? keyboardType;
  final bool obscure;
  final String? Function(String?)? validator;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onSubmitted;
  final TextCapitalization textCapitalization;
  final bool autofocus;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late bool _hidden = widget.obscure;

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color, width: 1.5),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink2,
          ),
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: widget.controller,
          obscureText: _hidden,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          inputFormatters: widget.inputFormatters,
          textCapitalization: widget.textCapitalization,
          autofocus: widget.autofocus,
          validator: widget.validator,
          onFieldSubmitted: widget.onSubmitted,
          cursorColor: AuthColors.ink,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: AuthColors.ink,
          ),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AuthColors.hint,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
            prefixIcon: Icon(widget.icon, size: 20, color: AuthColors.icon),
            prefixIconConstraints:
            const BoxConstraints(minWidth: 44, minHeight: 20),
            suffixIcon: widget.obscure
                ? IconButton(
              tooltip: _hidden ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _hidden = !_hidden),
              icon: Icon(
                _hidden
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
                color: AuthColors.icon,
              ),
            )
                : null,
            enabledBorder: _border(AuthColors.line),
            focusedBorder: _border(AuthColors.ink),
            errorBorder: _border(AuthColors.red),
            focusedErrorBorder: _border(AuthColors.red),
            errorStyle: const TextStyle(fontSize: 13, color: AuthColors.red),
          ),
        ),
      ],
    );
  }
}

/// Dark filled button. Shows a spinner while [loading].
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AuthColors.ink,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AuthColors.ink.withValues(alpha: 0.75),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        child: loading
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Colors.white,
          ),
        )
            : Text(label),
      ),
    );
  }
}

/// White outlined secondary button with a leading icon.
class AuthOutlineButton extends StatelessWidget {
  const AuthOutlineButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AuthColors.ink,
          side: const BorderSide(color: AuthColors.line, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// "or" divider line.
class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(height: 1, color: AuthColors.line)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'or',
            style: TextStyle(fontSize: 13, color: AuthColors.ink2),
          ),
        ),
        Expanded(child: Divider(height: 1, color: AuthColors.line)),
      ],
    );
  }
}

/// Centered footer like "New here? Create account".
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.prefix,
    required this.action,
    required this.onTap,
  });

  final String prefix;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Text.rich(
            TextSpan(
              text: '$prefix ',
              style: const TextStyle(fontSize: 15, color: AuthColors.ink2),
              children: [
                TextSpan(
                  text: action,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AuthColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded checkbox with a rich label.
class AuthCheckbox extends StatelessWidget {
  const AuthCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final InlineSpan label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: value ? AuthColors.ink : Colors.white,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: value ? AuthColors.ink : AuthColors.line,
                  width: 1.5,
                ),
              ),
              child: value
                  ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: AuthColors.ink2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}