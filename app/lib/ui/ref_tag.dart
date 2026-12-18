import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/codes.dart';
import '../l10n/strings.dart';
import 'kit.dart';
import 'theme.dart';

/// A reference code such as SND-7K3QXA; tap to copy it.
class RefTag extends StatelessWidget {
  final String id;
  const RefTag(this.id, {super.key});

  @override
  Widget build(BuildContext context) {
    final code = refCode(id);
    return Semantics(
      button: true,
      label: t('Ref {code}', {'code': code}),
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: () {
          Clipboard.setData(ClipboardData(text: code));
          toast(context, t('Copied {code}', {'code': code}));
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: K.surfaceMid, borderRadius: BorderRadius.circular(99)),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.tag_rounded, size: 14, color: K.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  code,
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(color: K.onSurfaceVariant, letterSpacing: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
