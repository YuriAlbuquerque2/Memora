import 'dart:io';
import 'package:llama_flutter_android/llama_flutter_android.dart';
import 'package:path_provider/path_provider.dart';

class IaService {
  static const String _nomeModelo =
      'qwen2.5-1.5b-instruct-q4_k_m.gguf';

  static const String _urlModelo =
      'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf';

  final LlamaController _controller = LlamaController();

  bool _modeloCarregado = false;
  bool get modeloCarregado => _modeloCarregado;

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
  }) async {
    final arquivo = await _obterArquivoModelo();

    if (await arquivo.exists() && await arquivo.length() > 0) {
      return;
    }

    final arquivoTemporario = File('${arquivo.path}.part');

    final cliente = HttpClient();

    try {
      final requisicao = await cliente.getUrl(Uri.parse(_urlModelo));
      final resposta = await requisicao.close();

      if (resposta.statusCode != HttpStatus.ok) {
        throw HttpException(
          'Falha ao baixar modelo. HTTP ${resposta.statusCode}',
        );
      }

      final tamanhoTotal = resposta.contentLength;
      var tamanhoRecebido = 0;

      final sink = arquivoTemporario.openWrite();

      try {
        await for (final parte in resposta) {
          sink.add(parte);
          tamanhoRecebido += parte.length;

          if (tamanhoTotal > 0) {
            onProgress?.call(tamanhoRecebido / tamanhoTotal);
          }
        }

        await sink.flush();
      } finally {
        await sink.close();
      }

      if (tamanhoTotal > 0 && tamanhoRecebido != tamanhoTotal) {
        throw const HttpException('Download incompleto.');
      }

      await arquivoTemporario.rename(arquivo.path);
      onProgress?.call(1.0);
    } catch (_) {
      if (await arquivoTemporario.exists()) {
        await arquivoTemporario.delete();
      }

      rethrow;
    } finally {
      cliente.close(force: true);
    }
  }

  Future<void> carregarModelo({
    void Function(double progresso)? onProgress,
  }) async {
    if (_modeloCarregado) return;

    final arquivo = await _obterArquivoModelo();

    if (!await arquivo.exists()) {
      throw Exception('O modelo ainda não foi baixado.');
    }

    final inscricao = _controller.loadProgress.listen((progresso) {
      onProgress?.call(progresso);
    });

    try {
      await _controller.loadModel(
        modelPath: arquivo.path,
        threads: 1,
        contextSize: 2048,
        gpuLayers: 0,
      );

      _modeloCarregado = true;
      onProgress?.call(1.0);
    } finally {
      await inscricao.cancel();
    }
  }

  Future<String> gerarResposta(String mensagem) async {
    if (!_modeloCarregado) {
      throw Exception('O modelo ainda não foi carregado.');
    }

    final resultado = StringBuffer();

    await for (final token in _controller.generateChat(
      messages: [
        ChatMessage(
          role: 'system',
          content: 'Você é o assistente local do aplicativo Memora. '
              'Responda em português brasileiro de forma objetiva.',
        ),
        ChatMessage(
          role: 'user',
          content: mensagem,
        ),
      ],
      template: 'chatml',
      maxTokens: 256,
      temperature: 0.2,
      topP: 0.9,
    )) {
      resultado.write(token);
    }

    return resultado.toString().trim();
  }

  Future<void> pararGeracao() async {
    await _controller.stop();
  }

  Future<void> dispose() async {
    _modeloCarregado = false;
    await _controller.dispose();
  }
}
