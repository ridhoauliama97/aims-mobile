import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/dashboard_widgets.dart';

final _mentionSplit = RegExp(r'(@[A-Za-z0-9][A-Za-z0-9._-]*)');

class CommentsSection extends ConsumerStatefulWidget {
  const CommentsSection({
    super.key,
    required this.entityType,
    required this.entityId,
  });

  final String entityType;
  final String entityId;

  @override
  ConsumerState<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends ConsumerState<CommentsSection> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  ({String entityType, String entityId}) get _key => (
    entityType: widget.entityType,
    entityId: widget.entityId,
  );

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (_sending) {
      return;
    }
    if (body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Komentar wajib diisi.')),
      );
      return;
    }
    if (body.length > 2000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Komentar maksimal 2000 karakter.')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await ref
          .read(commentRepositoryProvider)
          .create(
            entityType: widget.entityType,
            entityId: widget.entityId,
            body: body,
          );
      if (!mounted) {
        return;
      }
      _controller.clear();
      ref.invalidate(commentsProvider(_key));
    } on AppFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text(failure.message),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text('Gagal mengirim komentar.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(commentsProvider(_key));
    return DashboardSection(
      title: 'Komentar',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          value.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(),
            ),
            error: (_, _) => Row(
              children: [
                const Expanded(
                  child: Text(
                    'Gagal memuat komentar.',
                    style: TextStyle(color: AimsColors.muted),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(commentsProvider(_key)),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
            data: (comments) {
              if (comments.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Belum ada komentar.',
                    style: TextStyle(color: AimsColors.muted),
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final comment in comments)
                    Padding(
                      key: Key('comment-${comment.id}'),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  comment.authorName,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              if (comment.createdAt != null)
                                Text(
                                  formatDateTime(comment.createdAt!),
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          _MentionText(text: comment.body),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          TextField(
            key: Key('comment-field-${widget.entityType}'),
            controller: _controller,
            minLines: 1,
            maxLines: 3,
            maxLength: 2000,
            decoration: const InputDecoration(
              hintText: 'Tulis komentar... @username untuk menyebut',
              counterText: '',
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, _) {
                final enabled = !_sending && value.text.trim().isNotEmpty;
                return FilledButton(
                  key: Key('comment-send-${widget.entityType}'),
                  onPressed: enabled ? _send : null,
                  child: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Kirim komentar'),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MentionText extends StatelessWidget {
  const _MentionText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    var start = 0;
    for (final match in _mentionSplit.allMatches(text)) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(0),
          style: const TextStyle(
            color: AimsColors.blue,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      start = match.end;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start)));
    }
    return Text.rich(
      TextSpan(
        style: Theme.of(context).textTheme.bodyMedium,
        children: spans,
      ),
    );
  }
}
