import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

void main() {
  test('el paquete compila y expone su versión', () {
    expect(splitEngineVersion, isNotEmpty);
  });
}
