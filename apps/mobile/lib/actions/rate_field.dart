import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Pita korisnika za ocenu (1-5) i komentar, pa je upisuje u red operacija. Radi i bez mreže: ocena ostaje na
/// uređaju dok ne stigne na server, a konačnu odluku (npr. da je teren već ocenjen) donosi server.
Future<void> rateFieldWithDialog(
  BuildContext context,
  Reservation reservation,
) async {
  final bloc = context.read<FieldRatingBloc>();
  final answer = await showDialog<({int rating, String? comment})>(
    context: context,
    builder: (_) => const _RatingDialog(),
  );
  if (answer == null) return;
  bloc.add(
    FieldRatingSubmitted(
      reservation: reservation,
      rating: answer.rating,
      comment: answer.comment,
    ),
  );
}

class _RatingDialog extends StatefulWidget {
  const _RatingDialog();

  @override
  State<_RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<_RatingDialog> {
  final _comment = TextEditingController();
  int _rating = 0;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Oceni teren'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var star = minFieldRating; star <= maxFieldRating; star++)
                IconButton(
                  tooltip: 'Ocena $star',
                  icon: Icon(star <= _rating ? Icons.star : Icons.star_border),
                  onPressed: () => setState(() => _rating = star),
                ),
            ],
          ),
          TextField(
            controller: _comment,
            maxLength: maxRatingCommentLength,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Komentar (nije obavezan)',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Odustani'),
        ),
        FilledButton(
          onPressed: _rating == 0
              ? null
              : () {
                  final comment = _comment.text.trim();
                  Navigator.pop(context, (
                    rating: _rating,
                    comment: comment.isEmpty ? null : comment,
                  ));
                },
          child: const Text('Oceni'),
        ),
      ],
    );
  }
}
