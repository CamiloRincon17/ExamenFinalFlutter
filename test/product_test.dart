import 'package:flutter_test/flutter_test.dart';
import 'package:segundoparcialflutter/models/product.dart';

void main() {
  test('serializes inventory quantity for Supabase', () {
    final product = Product.fromJson({
      'id': 42,
      'title': 'Pastillas de freno',
      'price': 18.5,
      'description': 'Juego delantero',
      'category': 'Frenos',
      'image_url': '',
      'quantity': 7,
    });

    expect(product.quantity, 7);
    expect(product.toJson()['quantity'], 7);
    expect(product.toJson().containsKey('id'), isFalse);
  });

  test('defaults old inventory rows to zero quantity', () {
    final product = Product.fromJson({
      'title': 'Cadena',
      'price': 20,
      'description': 'Cadena de transmisión',
      'category': 'Transmisión',
      'image_url': '',
    });

    expect(product.quantity, 0);
  });
}
