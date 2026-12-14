import 'package:flutter/material.dart';

class SelecaoTipo extends StatelessWidget {
  final List<Map<String, dynamic>> tipos;
  final String? tipoSelecionado;
  final ValueChanged<String?> aoAlterar;

  const SelecaoTipo({
    super.key,
    required this.tipos,
    required this.tipoSelecionado,
    required this.aoAlterar,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      key: ValueKey(tipoSelecionado),
      initialValue: tipoSelecionado,
      decoration: const InputDecoration(
        labelText: 'Tipo',
        border: OutlineInputBorder(),
      ),
      hint: const Text('Selecione um tipo'),
      items: tipos.map((tipo) {
        return DropdownMenuItem<String>(
          value: tipo['id'].toString(),
          child: Text(
            tipo['name'].toString(),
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