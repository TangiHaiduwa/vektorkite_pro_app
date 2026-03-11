import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:vektorkit_pro/features/support/domain/support_repository.dart';

class AppSyncSupportRepository implements SupportRepository {
  const AppSyncSupportRepository();

  static const _createSupportTicketMutation = r'''
mutation CreateSupportTicket($input: CreateSupportTicketInput!) {
  createSupportTicket(input: $input) {
    id
  }
}
''';

  @override
  Future<void> createTicket({
    required SupportTicketType type,
    required String subject,
    required String message,
    String? bookingId,
  }) async {
    final user = await Amplify.Auth.getCurrentUser();
    final response = await Amplify.API
        .mutate(
          request: GraphQLRequest<String>(
            document: _createSupportTicketMutation,
            variables: {
              'input': {
                'type': supportTicketTypeToGraphql(type),
                'subject': subject.trim(),
                'message': message.trim(),
                'providerId': user.userId,
                'bookingId': bookingId?.trim().isEmpty == true ? null : bookingId,
              },
            },
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
  }
}
