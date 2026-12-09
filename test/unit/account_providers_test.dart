import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/profile/account_models.dart';
import 'package:sela/features/profile/account_repository.dart';

class _Account implements AccountRepository {
  Object? entitlementError;
  var exports = 0;

  @override
  Future<Entitlement> entitlement() async {
    final error = entitlementError;
    if (error is ApiException) throw error;
    return Entitlement.fromJson({'plan': 'premium'});
  }

  @override
  Future<String> exportData() async {
    exports++;
    return '{"ok":true}';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProviderContainer _container(_Account account) {
  final container = ProviderContainer(
    overrides: [accountRepositoryProvider.overrideWithValue(account)],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(entitlementProvider, (_, _) {});
  return container;
}

void main() {
  test('the plan card reads the entitlement', () async {
    final container = _container(_Account());

    final plan = await container.read(entitlementProvider.future);

    expect(plan, isNotNull);
  });

  test('a failed read is no plan, never an error on the profile', () async {
    final account = _Account()
      ..entitlementError = const ApiException(
        code: 'CONNECTION_ERROR',
        message: 'offline',
      );
    final container = _container(account);

    final plan = await container.read(entitlementProvider.future);

    expect(plan, isNull);
    expect(container.read(entitlementProvider).hasError, isFalse);
  });

  test('the export button asks the repository for the data', () async {
    final account = _Account();
    final container = _container(account);

    final json = await container.read(exportDataProvider)();

    expect(json, '{"ok":true}');
    expect(account.exports, 1);
  });
}
