import 'package:supabase_flutter/supabase_flutter.dart';

class CategoriasService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ============================================================
  // CATEGORIAS
  // ============================================================

  Future<List<Map<String, dynamic>>> listarCategorias(
    String userId,
  ) async {
    final response = await _supabase
        .from('categories')
        .select('id, name, icon, show_on_home, home_position, description')
        .eq('user_id', userId)
        .order('name');

    return List<Map<String, dynamic>>.from(response);
  }

  Future<Map<String, dynamic>> buscarCategoria(
    String categoriaId,
  ) async {
    final response = await _supabase
        .from('categories')
        .select('id, name, icon, show_on_home, home_position, description')
        .eq('id', categoriaId)
        .single();

    return Map<String, dynamic>.from(response);
  }

  Future<Map<String, dynamic>> criarCategoria({
    required String userId,
    required String nome,
    required String icone,
    String? descricao,
  }) async {
    if (nome.trim().isEmpty) {
      throw ArgumentError('O nome da categoria é obrigatório.');
    }

    final response = await _supabase
        .from('categories')
        .insert({
          'user_id': userId,
          'name': nome.trim(),
          'icon': icone,
          'show_on_home': false,
          'description': descricao
        })
        .select()
        .single();

    return Map<String, dynamic>.from(response);
  }

  Future<void> atualizarCategoria({
    required String categoriaId,
    required String nome,
    required String icone,
    String? descricao,
  }) async {
    if (nome.trim().isEmpty) {
      throw ArgumentError('O nome da categoria é obrigatório.');
    }

    await _supabase
        .from('categories')
        .update({
          'name': nome.trim(),
          'icon': icone,
          'description': descricao
        })
        .eq('id', categoriaId);
  }

  Future<void> excluirCategoria(String categoriaId) async {
    final categoria = await buscarCategoria(categoriaId);

    if (categoria['name'].toString().toLowerCase() == 'geral') {
      throw StateError('A categoria Geral não pode ser excluída.');
    }

    // Impede a exclusão caso existam memórias nessa categoria.
    final memorias = await _supabase
        .from('memories')
        .select('id')
        .eq('category_id', categoriaId)
        .limit(1);

    if (memorias.isNotEmpty) {
      throw StateError(
        'Não é possível excluir uma categoria que possui memórias.',
      );
    }

    await _supabase
        .from('categories')
        .delete()
        .eq('id', categoriaId);
  }

  // ============================================================
  // TIPOS DE INFORMAÇÃO
  // ============================================================

  Future<List<Map<String, dynamic>>> listarTipos(
    String categoriaId,
  ) async {
    final response = await _supabase
        .from('information_types')
        .select('id, name, category_id, description')
        .eq('category_id', categoriaId)
        .order('name');

    return List<Map<String, dynamic>>.from(response);
  }

  Future<Map<String, dynamic>> criarTipo({
    required String categoriaId,
    required String nome,
    String? descricao
  }) async {
    if (nome.trim().isEmpty) {
      throw ArgumentError('O nome do tipo é obrigatório.');
    }

    final response = await _supabase
        .from('information_types')
        .insert({
          'category_id': categoriaId,
          'name': nome.trim(),
          'description': descricao
        })
        .select()
        .single();

    return Map<String, dynamic>.from(response);
  }

  Future<void> atualizarTipo({
    required String tipoId,
    required String nome,
    String? descricao
  }) async {
    if (nome.trim().isEmpty) {
      throw ArgumentError('O nome do tipo é obrigatório.');
    }

    await _supabase
        .from('information_types')
        .update({
          'name': nome.trim(),
          'description': descricao
        })
        .eq('id', tipoId);
  }

  Future<void> excluirTipo(String tipoId) async {
    // Verifica se existem memórias utilizando este tipo.
    final memorias = await _supabase
        .from('memories')
        .select('id')
        .eq('type_id', tipoId)
        .limit(1);

    if (memorias.isNotEmpty) {
      throw StateError(
        'Não é possível excluir este tipo porque existem memórias '
        'associadas a ele.',
      );
    }

    await _supabase
        .from('information_types')
        .delete()
        .eq('id', tipoId);
  }

  // ============================================================
  // CAMPOS
  // ============================================================

  Future<List<Map<String, dynamic>>> listarCampos(
    String tipoId,
  ) async {
    final response = await _supabase
        .from('fields')
        .select('id, type_id, name, field_type, required')
        .eq('type_id', tipoId)
        .order('name');

    return List<Map<String, dynamic>>.from(response);
  }

  Future<Map<String, dynamic>> criarCampo({
    required String tipoId,
    required String nome,
    required String tipoDado,
    required bool obrigatorio,
  }) async {
    if (nome.trim().isEmpty) {
      throw ArgumentError('O nome do campo é obrigatório.');
    }

    final response = await _supabase
        .from('fields')
        .insert({
          'type_id': tipoId,
          'name': nome.trim(),
          'field_type': tipoDado,
          'required': obrigatorio,
        })
        .select()
        .single();

    return Map<String, dynamic>.from(response);
  }

  Future<void> atualizarCampo({
    required String campoId,
    required String nome,
    required String tipoDado,
    required bool obrigatorio,
  }) async {
    if (nome.trim().isEmpty) {
      throw ArgumentError('O nome do campo é obrigatório.');
    }

    await _supabase
        .from('fields')
        .update({
          'name': nome.trim(),
          'field_type': tipoDado,
          'required': obrigatorio,
        })
        .eq('id', campoId);
  }


  Future<void> excluirCampo(String campoId) async {
    final vinculos = await _supabase
        .from('memory_fields')
        .select('id')
        .eq('field_id', campoId)
        .limit(1);

    if (vinculos.isNotEmpty) {
      throw StateError(
        'Este campo já está sendo utilizado em uma memória. '
        'Não é possível excluí-lo.',
      );
    }

    await _supabase
        .from('fields')
        .delete()
        .eq('id', campoId);
  }

  // Retorna a estrutura completa de categorias, tipos e campos.
  // Esse método será utilizado para fornecer contexto à IA local.
  Future<List<Map<String, dynamic>>> listarEstruturaCompleta(
    String userId,
  ) async {
    final categorias = await _supabase
        .from('categories')
        .select('id, name, icon, show_on_home, home_position, description')
        .eq('user_id', userId)
        .order('name');

    final resultado = List<Map<String, dynamic>>.from(categorias);
    if (resultado.isEmpty) return resultado;

    final categoriaIds = resultado
        .map((categoria) => categoria['id'].toString())
        .toList();

    final tiposResponse = await _supabase
        .from('information_types')
        .select('id, name, category_id, description')
        .inFilter('category_id', categoriaIds)
        .order('name');

    final tipos = List<Map<String, dynamic>>.from(tiposResponse);
    final tipoIds = tipos.map((tipo) => tipo['id'].toString()).toList();

    List<Map<String, dynamic>> campos = [];
    if (tipoIds.isNotEmpty) {
      final camposResponse = await _supabase
          .from('fields')
          .select('id, type_id, name, field_type, required')
          .inFilter('type_id', tipoIds)
          .order('name');

      campos = List<Map<String, dynamic>>.from(camposResponse);
    }

    for (final categoria in resultado) {
      final tiposDaCategoria = tipos
          .where((tipo) =>
              tipo['category_id'].toString() == categoria['id'].toString())
          .map((tipo) {
        final camposDoTipo = campos
            .where((campo) =>
                campo['type_id'].toString() == tipo['id'].toString())
            .toList();

        return <String, dynamic>{
          ...tipo,
          'fields': camposDoTipo,
        };
      }).toList();

      categoria['types'] = tiposDaCategoria;
    }

    return resultado;
  }

}
