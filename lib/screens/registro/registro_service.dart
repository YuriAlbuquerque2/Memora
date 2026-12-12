import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RegistroService {
  final SupabaseClient supabase;

  RegistroService(this.supabase);

  Future<Map<String, dynamic>> buscarRegistro(
    String memoryId,
    String userId,
  ) async {
    final memoria = await supabase
        .from('memories')
        .select('id, content, category_id, type_id, created_at')
        .eq('id', memoryId)
        .eq('user_id', userId)
        .single();

    return memoria;
  }

  Future<List<Map<String, dynamic>>> buscarValoresCampos(
    String memoryId,
  ) async {
    final response = await supabase
        .from('memory_fields')
        .select('field_id, value')
        .eq('memory_id', memoryId);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> buscarTipos(
    String categoryId,
  ) async {
    final response = await supabase
        .from('information_types')
        .select('id, name')
        .eq('category_id', categoryId)
        .order('name');

    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> buscarCampos(
    String typeId,
  ) async {
    final response = await supabase
        .from('fields')
        .select('id, name, field_type, required')
        .eq('type_id', typeId)
        .order('name');

    return List<Map<String, dynamic>>.from(response);
  }


  void _validarDadosRegistro({
    required String? categoryId,
    required String? typeId,
    required String content,
    required List<Map<String, dynamic>> campos,
    required Map<String, TextEditingController> fieldControllers,
  }) {
    if (content.trim().isEmpty) {
      throw ArgumentError('O conteúdo do registro não pode ficar vazio.');
    }

    if (categoryId == null || categoryId.isEmpty) {
      throw ArgumentError('Selecione uma categoria.');
    }

    if (typeId == null || typeId.isEmpty) {
      throw ArgumentError('Selecione um tipo.');
    }

    for (final campo in campos) {
      if (campo['required'] == true) {
        final fieldId = campo['id'].toString();
        final valor = fieldControllers[fieldId]?.text.trim() ?? '';

        if (valor.isEmpty) {
          throw ArgumentError(
            'Preencha o campo obrigatório "${campo['name']}".',
          );
        }
      }
    }
  }

  Future<void> salvarNovoRegistro({
    required String userId,
    required String? categoryId,
    required String? typeId,
    required String content,
    required List<Map<String, dynamic>> campos,
    required Map<String, TextEditingController> fieldControllers,
  }) async {
    _validarDadosRegistro(
      categoryId: categoryId,
      typeId: typeId,
      content: content,
      campos: campos,
      fieldControllers: fieldControllers,
    );

    final memoria = await supabase
        .from('memories')
        .insert({
          'user_id': userId,
          'category_id': categoryId,
          'type_id': typeId,
          'content': content.trim(),
        })
        .select('id')
        .single();

    final memoryId = memoria['id'];

    final valoresCampos = campos.map((campo) {
      final fieldId = campo['id'].toString();
      final texto = fieldControllers[fieldId]?.text.trim();

      return {
        'memory_id': memoryId,
        'field_id': campo['id'],
        'value': texto?.isEmpty == true ? null : texto,
      };
    }).toList();

    if (valoresCampos.isNotEmpty) {
      await supabase
          .from('memory_fields')
          .insert(valoresCampos);
    }
  }

  Future<void> atualizarRegistro({
    required String memoryId,
    required String userId,
    required String? categoryId,
    required String? typeId,
    required String content,
    required List<Map<String, dynamic>> campos,
    required Map<String, TextEditingController> fieldControllers,
  }) async {
    _validarDadosRegistro(
      categoryId: categoryId,
      typeId: typeId,
      content: content,
      campos: campos,
      fieldControllers: fieldControllers,
    );

    await supabase
        .from('memories')
        .update({
          'category_id': categoryId,
          'type_id': typeId,
          'content': content.trim(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', memoryId)
        .eq('user_id', userId);

    await supabase
        .from('memory_fields')
        .delete()
        .eq('memory_id', memoryId);

    final valoresCampos = campos.map((campo) {
      final fieldId = campo['id'].toString();
      final texto = fieldControllers[fieldId]?.text.trim();

      return {
        'memory_id': memoryId,
        'field_id': campo['id'],
        'value': texto?.isEmpty == true ? null : texto,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
    }).toList();

    if (valoresCampos.isNotEmpty) {
      await supabase
          .from('memory_fields')
          .insert(valoresCampos);
    }
  }

  Future<void> excluirRegistro({
    required String memoryId,
    required String userId,
  }) async {
    await supabase
        .from('memories')
        .delete()
        .eq('id', memoryId)
        .eq('user_id', userId);
  }


  // =========================
  // CRUD DE LEMBRETES
  // =========================

  // Listar lembretes de um registro.
  Future<List<Map<String, dynamic>>> buscarLembretes(
    String memoryId,
  ) async {
    final response = await supabase
        .from('reminders')
        .select('id, memory_id, remind_at, active, created_at')
        .eq('memory_id', memoryId)
        .order('remind_at');

    return List<Map<String, dynamic>>.from(response);
  }

  // Criar um novo lembrete.
  Future<Map<String, dynamic>> criarLembrete({
    required String memoryId,
    required DateTime dataHora,
  }) async {
    final response = await supabase
        .from('reminders')
        .insert({
          'memory_id': memoryId,
          'remind_at': dataHora.toUtc().toIso8601String(),
          'active': true,
        })
        .select('id, memory_id, remind_at, active, created_at')
        .single();

    return response;
  }

  // Atualizar um lembrete existente.
  Future<void> atualizarLembrete({
    required String reminderId,
    required DateTime dataHora,
    required bool ativo,
  }) async {
    await supabase
        .from('reminders')
        .update({
          'remind_at': dataHora.toUtc().toIso8601String(),
          'active': ativo,
        })
        .eq('id', reminderId);
  }

  // Excluir um lembrete.
  Future<void> excluirLembrete(
    String reminderId,
  ) async {
    await supabase
        .from('reminders')
        .delete()
        .eq('id', reminderId);
  }


}
