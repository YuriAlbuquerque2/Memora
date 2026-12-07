import 'package:flutter/material.dart';

class MenuRegistro extends StatelessWidget {
  final bool permiteExcluir;
  final VoidCallback aoExcluir;
  final VoidCallback aoAdicionarLembrete;

  const MenuRegistro({
    super.key,
    required this.permiteExcluir,
    required this.aoExcluir,
    required this.aoAdicionarLembrete,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton(
      icon: const Icon(Icons.more_vert),
      onSelected: (valor) {
        if (valor == 'adicionar lembrete') {
          aoAdicionarLembrete();
        }

        if (valor == 'excluir registro') {
          aoExcluir();
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'adicionar lembrete',
          child: Text('Adicionar Lembrete'),
        ),
        if (permiteExcluir)
          const PopupMenuItem(
            value: 'excluir registro',
            child: Text('Excluir Registro'),
          ),
      ],
    );
  }
}