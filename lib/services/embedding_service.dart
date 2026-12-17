import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Converte textos em vetores usando o EmbeddingGemma (300M), 100% no aparelho.
/// Textos com significado parecido geram vetores parecidos.
class EmbeddingService {
  static final EmbeddingService _instancia = EmbeddingService._();
  factory EmbeddingService() => _instancia;
  EmbeddingService._();

  static const MethodChannel _canal = MethodChannel('memora/embeddings');

  static const String _nomeModelo = 'embeddinggemma-300M-Q8_0.gguf';
  static const String _urlModelo =
      'https://huggingface.co/ggml-org/embeddinggemma-300M-GGUF/resolve/main/embeddinggemma-300M-Q8_0.gguf';

  bool _carregado = false;
  bool get carregado => _carregado;

  Future<void>? _carregamento;
  Future<void>? _download;

  Future<File> _obterArquivoModelo() async {
    final diretorio = await getApplicationSupportDirectory();
    return File('${diretorio.path}/$_nomeModelo');
  }

  Future<bool> modeloExiste() async {
    final arquivo = await _obterArquivoModelo();
    return arquivo.existsSync() && await arquivo.length() > 0;
  }

  Future<void> baixarModelo({
    void Function(double progresso)? onProgress,
  }) {
    return _download ??= _baixarModelo(onProgress).whenComplete(() {
      _download = null;
    });
  }

  Future<void> _baixarModelo(void Function(double)? onProgress) async {
    final arquivo = await _obterArquivoModelo();

    if (await arquivo.exists() && await arquivo.length() > 0) return;

    final temporario = File('${arquivo.path}.part');
    final cliente = HttpClient();

    try {
      final requisicao = await cliente.getUrl(Uri.parse(_urlModelo));
      final resposta = await requisicao.close();

      if (resposta.statusCode != HttpStatus.ok) {
        throw HttpException(
          'Falha ao baixar o modelo de embeddings. HTTP ${resposta.statusCode}',
        );
      }

      final total = resposta.contentLength;
      var recebido = 0;
      final sink = temporario.openWrite();

      try {
        await for (final parte in resposta) {
          sink.add(parte);
          recebido += parte.length;
          if (total > 0) onProgress?.call(recebido / total);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (total > 0 && recebido != total) {
        throw const HttpException('Download incompleto.');
      }

      await temporario.rename(arquivo.path);
      onProgress?.call(1.0);
    } catch (_) {
      if (await temporario.exists()) await temporario.delete();
      rethrow;
    } finally {
      cliente.close(force: true);
    }
  }

  Future<void> carregar() {
    if (_carregado) return Future.value();

    return _carregamento ??= _carregar().whenComplete(() {
      _carregamento = null;
    });
  }

  Future<void> _carregar() async {
    final arquivo = await _obterArquivoModelo();

    if (!await arquivo.exists()) {
      throw Exception('O modelo de embeddings ainda não foi baixado.');
    }

    await _canal.invokeMethod('load', {'path': arquivo.path, 'threads': 4});
    _carregado = true;
  }


  /// Libera o modelo nativo de embeddings para reduzir o uso de memória.
  Future<void> descarregar() async {
    if (!_carregado) return;

    await _canal.invokeMethod<void>('free');
    _carregado = false;
  }

  Future<List<Float32List>> _gerar(List<String> textos) async {
    if (!_carregado) throw Exception('Modelo de embeddings não carregado.');

    final resposta = await _canal.invokeMethod('embed', {'texts': textos});

    return (resposta as List).map((v) => v as Float32List).toList();
  }

  /// Texto digitado pelo usuário (o que se quer classificar).
  Future<Float32List> embedConsulta(String texto) async {
    final vetores = await _gerar(['task: search result | query: $texto']);
    return vetores.first;
  }

  /// Descrições das opções (categoria > tipo).
  Future<List<Float32List>> embedDocumentos(List<String> textos) =>
      _gerar(textos);

  /// Os vetores já vêm normalizados, então o produto escalar é o cosseno.
  static double similaridade(Float32List a, Float32List b) {
    final n = math.min(a.length, b.length);
    var soma = 0.0;
    for (var i = 0; i < n; i++) {
      soma += a[i] * b[i];
    }
    return soma;
  }
}