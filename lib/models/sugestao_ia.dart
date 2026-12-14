import 'dart:convert';

class SugestaoIA {
  final String? categoria;
  final String? tipo;
  final Map<String, dynamic> campos;

  const SugestaoIA({
    this.categoria,
    this.tipo,
    this.campos = const {},
  });

  factory SugestaoIA.fromJson(Map<String, dynamic> json) {
    final camposJson = json['campos'];

    String? obterTexto(dynamic valor) {
      if (valor == null) return null;

      final texto = valor.toString().trim();

      return texto.isEmpty ? null : texto;
    }

    return SugestaoIA(
      categoria: obterTexto(json['categoria']),
      tipo: obterTexto(json['tipo']),
      campos: camposJson is Map
          ? Map<String, dynamic>.from(camposJson)
          : {},
    );
  }

  factory SugestaoIA.fromText(String resposta) {
    var texto = resposta.trim();

    // Remove blocos Markdown, caso existam.
    if (texto.startsWith('```')) {
      texto = texto.replaceFirst(
        RegExp(r'^```(?:json)?\s*'),
        '',
      );

      texto = texto.replaceFirst(
        RegExp(r'\s*```$'),
        '',
      );
    }

    // Tenta localizar o objeto JSON mesmo que haja
    // alguma explicação antes ou depois dele.
    final inicio = texto.indexOf('{');
    final fim = texto.lastIndexOf('}');

    if (inicio == -1 || fim == -1 || fim < inicio) {
      throw const FormatException(
        'A resposta da IA não contém um objeto JSON.',
      );
    }

    texto = texto.substring(inicio, fim + 1);

    final resultado = jsonDecode(texto);

    if (resultado is! Map<String, dynamic>) {
      throw const FormatException(
        'A resposta da IA não contém um objeto JSON válido.',
      );
    }

    return SugestaoIA.fromJson(resultado);
  }

  Map<String, dynamic> toJson() {
    return {
      'categoria': categoria,
      'tipo': tipo,
      'campos': campos,
    };
  }
}
