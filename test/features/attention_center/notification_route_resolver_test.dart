import 'package:flutter_test/flutter_test.dart';
import 'package:rideapp/features/attention_center/domain/services/notification_route_resolver.dart';

void main() {
  group('NotificationRouteResolver', () {
    test('routes explicit deepLinkRoute when present', () {
      expect(
        NotificationRouteResolver.resolveFromPayload(const {
          'type': 'SYSTEM',
          'deepLinkRoute': '/workspaces/ws1/notes/n99',
        }),
        '/workspaces/ws1/notes/n99',
      );
    });

    test('resolves NOTE_REMINDER, WORKSPACE_INVITE, BUDGET_ALERT, SETTLEMENT, NEW_FOLLOWER', () {
      expect(
        NotificationRouteResolver.resolveFromPayload(const {
          'type': 'NOTE_REMINDER',
          'workspaceId': 'ws-andes',
          'noteId': 'note-7',
        }),
        '/workspaces/ws-andes/notes/note-7',
      );

      expect(
        NotificationRouteResolver.resolveFromPayload(const {
          'type': 'WORKSPACE_INVITE',
          'workspaceId': 'ws-andes',
          'inviteId': 'inv-1',
          'token': 'abc123',
        }),
        '/workspaces/ws-andes/join?inviteId=inv-1&token=abc123',
      );

      expect(
        NotificationRouteResolver.resolveFromPayload(const {
          'type': 'BUDGET_ALERT',
          'workspaceId': 'ws-andes',
        }),
        '/budgets',
      );

      expect(
        NotificationRouteResolver.resolveFromPayload(const {
          'type': 'SETTLEMENT_RECORDED',
          'workspaceId': 'ws-andes',
        }),
        '/budgets',
      );

      expect(
        NotificationRouteResolver.resolveFromPayload(const {
          'type': 'NEW_FOLLOWER',
          'followerUid': 'u-camila',
        }),
        '/community',
      );

      expect(
        NotificationRouteResolver.resolveFromPayload(const {
          'type': 'SYSTEM',
          'scoreId': 'sc-42',
        }),
        '/s/sc-42',
      );
    });
  });
}
