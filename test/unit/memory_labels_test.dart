import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/memory/memory_labels.dart';

void main() {
  test('memory categories are shown in Indonesian', () {
    expect(memoryCategoryLabel('work'), 'Pekerjaan');
    expect(memoryCategoryLabel('Pekerjaan'), 'Pekerjaan');
    expect(memoryCategoryLabel('hobi'), 'Hobi');
    expect(memoryCategoryLabel(null), 'Lainnya');
  });

  test('server error text is never shown, app-written text is kept', () {
    const server = ApiException(
      code: 'SOMETHING_NEW',
      message: 'An unexpected error occurred.',
      statusCode: 400,
    );
    expect(server.userMessage, 'Terjadi kesalahan. Coba lagi.');

    const local = ApiException(
      code: 'LOCAL_CONFLICT',
      message: 'Jurnal ini memiliki konflik sinkronisasi.',
      statusCode: 409,
    );
    expect(local.userMessage, 'Jurnal ini memiliki konflik sinkronisasi.');
  });
}
