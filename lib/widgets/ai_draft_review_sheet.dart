import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:infinity/l10n/app_localizations.dart';

import '../services/product_description_service.dart';
import '../utils/constants.dart';
import '../utils/tokens.dart';

/// What the seller kept of the AI's draft, after reading it.
class AiDraftDecision {
  const AiDraftDecision({required this.summary, required this.bullets});

  final String summary;
  final List<String> bullets;

  /// The text for the description box.
  String get description => ProductDescriptionAi.compose(summary, bullets);
}

/// The human-in-the-loop step of "Generate with AI".
///
/// The writer's answer never goes straight into the description box. It opens
/// here, every line in its own editable field, with the facts the model could
/// not know listed under "buyers will ask about" — and only "Use this text"
/// hands it over. The sheet is small on purpose: a summary and three or four
/// points fit a six-inch screen, which is the whole reason the writer is asked
/// for that and not for a page. Returns null when the seller discards it.
Future<AiDraftDecision?> showAiDraftReview(
  BuildContext context,
  ProductDescriptionDraft draft, {
  String? notice,
}) {
  return showModalBottomSheet<AiDraftDecision>(
    context: context,
    isScrollControlled: true,
    // A tap outside is too easy a way to lose a draft that took ten seconds
    // to write: the two buttons are the two ways out.
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => AiDraftReviewSheet(draft: draft, notice: notice),
  );
}

class AiDraftReviewSheet extends StatefulWidget {
  const AiDraftReviewSheet({super.key, required this.draft, this.notice});

  final ProductDescriptionDraft draft;

  /// One line about where the draft came from when the model did not write
  /// it (no key, provider down), shown over the fields.
  final String? notice;

  @override
  State<AiDraftReviewSheet> createState() => _AiDraftReviewSheetState();
}

class _AiDraftReviewSheetState extends State<AiDraftReviewSheet> {
  late final TextEditingController _summary;
  late final List<TextEditingController> _bullets;

  @override
  void initState() {
    super.initState();
    _summary = TextEditingController(text: widget.draft.summary)
      ..addListener(_changed);
    // Always maxBullets boxes: an empty one is how the seller adds the point
    // the model left out, and an emptied one is how a wrong point is dropped.
    _bullets = List.generate(ProductDescriptionAi.maxBullets, (i) {
      final bullets = widget.draft.bullets;
      final text = i < bullets.length ? bullets[i] : '';
      return TextEditingController(text: text)..addListener(_changed);
    });
  }

  @override
  void dispose() {
    _summary.dispose();
    for (final c in _bullets) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed() => setState(() {});

  List<String> get _keptBullets => [
    for (final c in _bullets)
      if (ProductDescriptionAi.countWords(c.text) >= 2) c.text.trim(),
  ];

  int get _words => ProductDescriptionAi.countWords(
    ProductDescriptionAi.compose(_summary.text, _keptBullets),
  );

  /// Why "Use this text" is off, or null when it is on. The rule is the
  /// function's rule, said again here because the seller is the one editing.
  String? _problem(AppLocalizations l10n) {
    if (_summary.text.trim().isEmpty) return l10n.aiReviewNeedSummary;
    if (_keptBullets.length < ProductDescriptionAi.minBullets) {
      return l10n.aiReviewNeedBullets(ProductDescriptionAi.minBullets);
    }
    if (_words > ProductDescriptionAi.maxWords) {
      return l10n.aiReviewTooLong(_words, ProductDescriptionAi.maxWords);
    }
    return null;
  }

  void _use() {
    Navigator.of(context).pop(
      AiDraftDecision(summary: _summary.text.trim(), bullets: _keptBullets),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final problem = _problem(l10n);
    final checks = widget.draft.checks;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: AppConstants.cardBorder,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  AppSpacing.lg,
                  AppSpacing.gutter,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Iconsax.magicpen,
                      color: AppConstants.primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.aiReviewTitle,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppConstants.textPrimaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.gutter,
                  ),
                  children: [
                    _Note(
                      icon: Iconsax.warning_2,
                      text: l10n.aiReviewIntro,
                      color: AppConstants.primaryColor,
                    ),
                    if (widget.notice != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _Note(
                        icon: Iconsax.info_circle,
                        text: widget.notice!,
                        color: AppConstants.textSecondaryColor,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    _Label(l10n.aiReviewSummaryLabel),
                    TextField(
                      controller: _summary,
                      maxLines: 3,
                      minLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _Label(
                      l10n.aiReviewBulletsLabel(
                        ProductDescriptionAi.minBullets,
                        ProductDescriptionAi.maxBullets,
                      ),
                    ),
                    for (var i = 0; i < _bullets.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: TextField(
                          controller: _bullets[i],
                          maxLines: 2,
                          minLines: 1,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            prefixText: '\u2022 ',
                            hintText: i >= ProductDescriptionAi.minBullets
                                ? l10n.aiReviewOptionalPoint
                                : null,
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    if (checks.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _Label(l10n.aiReviewCheckLabel),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final c in checks)
                            Chip(
                              avatar: const Icon(Iconsax.tick_square, size: 14),
                              label: Text(
                                c,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      problem ??
                          l10n.addProductWordCount(
                            _words,
                            ProductDescriptionAi.maxWords,
                          ),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: problem == null
                            ? FontWeight.w400
                            : FontWeight.w600,
                        color: problem == null
                            ? AppConstants.textSecondaryColor
                            : AppConstants.dangerColor,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  AppSpacing.sm,
                  AppSpacing.gutter,
                  AppSpacing.lg,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          l10n.aiReviewDiscard,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: problem == null ? _use : null,
                        icon: const Icon(Iconsax.tick_circle, size: 18),
                        label: Text(
                          l10n.aiReviewUse,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppConstants.textPrimaryColor,
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: AppConstants.textPrimaryColor,
            ),
          ),
        ),
      ],
    );
  }
}
