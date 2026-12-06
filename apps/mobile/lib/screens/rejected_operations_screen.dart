import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:messages/messages.dart';

/// Izmene koje je server odbio (`/rejected`): šta je pokušano, zašto nije primenjeno i kada. Odbijanje ostaje u
/// lokalnoj bazi dok ga korisnik ne potvrdi.
class RejectedOperationsScreen extends StatelessWidget {
  const RejectedOperationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RejectedOperationsBloc, RejectedOperationsState>(
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: const Text('Izmene koje nisu primenjene'),
          actions: [
            if (state.count > 1)
              TextButton(
                onPressed: () => context.read<RejectedOperationsBloc>().add(
                  const AllRejectionsAcknowledged(),
                ),
                child: const Text('Potvrdi sve'),
              ),
          ],
        ),
        body: state.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    noRejectedChangesMessage,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final operation in state.rejected)
                    Card(
                      key: ValueKey(operation.key),
                      child: ListTile(
                        leading: const Icon(Icons.error_outline),
                        title: Text(operationTitle(operation.operation)),
                        subtitle: Text(queuedOperationMessage(operation)),
                        trailing: TextButton(
                          onPressed: () => context
                              .read<RejectedOperationsBloc>()
                              .add(RejectionAcknowledged(operation.key)),
                          child: const Text('Potvrdi'),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
