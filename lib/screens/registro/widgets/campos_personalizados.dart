import 'package:flutter/material.dart';

class CamposPersonalizados extends StatelessWidget {
  final List<Map<String, dynamic>> campos;
  final Map<String, TextEditingController> fieldControllers;
  final Future<void> Function(String fieldId) selecionarData;
  final Future<void> Function(String fieldId) selecionarHorario;
  final VoidCallback? onChanged;

  const CamposPersonalizados({
    super.key,
    required this.campos,
    required this.fieldControllers,
    required this.selecionarData,
    required this.selecionarHorario,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: campos.map((campo) {
        final fieldId = campo['id'].toString();
        final fieldType = campo['field_type'];

        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Row(
            children: [
              Text(
                '${campo['name']}:',
                style: TextStyle(
                  fontSize: 18,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: fieldControllers[fieldId],
                  maxLines: 1,
                  readOnly: fieldType == 'date' || fieldType == 'time',
                  keyboardType: fieldType == 'numeric'
                      ? TextInputType.number
                      : TextInputType.text,
                  onChanged: (_) => onChanged?.call(),
                  onTap: () async {
                    if (fieldType == 'date') {
                      await selecionarData(fieldId);
                    } else if (fieldType == 'time') {
                      await selecionarHorario(fieldId);
                    }
                  },
                  decoration: const InputDecoration(
                    hintText: 'Digite aqui',
                    border: InputBorder.none,
                    isDense: true,
                    hintStyle: TextStyle(
                      color: Color.fromARGB(255, 200, 200, 200),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
