import 'package:flutter/material.dart';

class CategoriaIcone {
  static IconData obter(String? nome) {
    switch (nome) {
      case 'saude':
        return Icons.local_hospital;

      case 'carrinho_de_compras':
        return Icons.shopping_cart;

      case 'livro':
        return Icons.book;

      case 'lampada':
        return Icons.lightbulb;

      case 'dinheiro':
        return Icons.money;

      case 'casa':
        return Icons.house;

      case 'maleta':
        return Icons.work;

      case 'veiculo':
        return Icons.fire_truck;

      case 'aviao':
        return Icons.airplanemode_active;

      case 'prato':
        return Icons.restaurant;

      case 'televisao':
        return Icons.tv;

      case 'geral':
        return Icons.list;

      default:
        return Icons.folder;
    }
  }
}
