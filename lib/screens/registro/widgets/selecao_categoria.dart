import 'package:flutter/material.dart';

class SelecaoCategoria extends StatelessWidget {
  final List<Map<String, dynamic>> categorias;
  final String? categoriaSelecionada;
  final ValueChanged<String?> aoAlterar;

  const SelecaoCategoria({
    super.key,
    required this.categorias,
    required this.categoriaSelecionada,
    required this.aoAlterar,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      key: ValueKey(categoriaSelecionada),
      initialValue: categoriaSelecionada,

      decoration: const InputDecoration(
        labelText: 'Categoria',
        border: OutlineInputBorder(),
      ),

      hint: const Text('Selecione uma categoria'),

      items: categorias.map((categoria) {
        return DropdownMenuItem<String>(
          value: categoria['id'].toString(),
          child: Text(
            categoria['name'].toString(),
            style: TextStyle(
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
        );
      }).toList(),

      onChanged: aoAlterar,
    );
  }
}
