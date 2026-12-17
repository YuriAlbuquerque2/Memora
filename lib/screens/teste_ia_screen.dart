import 'package:flutter/material.dart';
import '../services/ia_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'categorias/categorias_service.dart';
import 'dart:convert';
import 'package:memora/services/embedding_service.dart';
import 'package:memora/services/classificador_service.dart';

class TesteIaScreen extends StatefulWidget {
  const TesteIaScreen({super.key});

  @override
  State<TesteIaScreen> createState() => _TesteIaScreenState();
}

class _TesteIaScreenState extends State<TesteIaScreen> {
  final IaService _iaService = IaService();
  final TextEditingController _mensagemController =
      TextEditingController();

  bool _modeloExiste = false;
  bool _baixando = false;
  bool _carregando = false;
  bool _gerando = false;

  double _progressoDownload = 0;
  double _progressoCarregamento = 0;

  String _status = 'Verificando modelo...';
  String _resposta = '';

  bool get _ocupado => _baixando || _carregando || _gerando;

  @override
  void initState() {
    super.initState();
    _verificarModelo();
  }

  Future<void> _rodarBateria() async {
  final userId = Supabase.instance.client.auth.currentUser!.id;
  final estrutura =
      await CategoriasService().listarEstruturaCompleta(userId);

    final casos = {
      'Assistir Brasil x Argentina pela copa do mundo amanhã': 'Geral > Anotações',
      'Tenho uma prova de Engenharia de Software amanhã, às 14h, na sala 03':
          'Estudos > Prova',
      'Ir no supermercado hoje para comprar arroz, feijão, alface e tomate':
          'Compras > Lista de compras',
      'Consulta dermatológica dia 16/12/2026 às 10h na Clínica X':
          'Saúde > Consulta',
      'Lavar a louça assim que terminar de almoçar': 'Casa > Tarefa doméstica',
      'Pagar o boleto da internet sexta': 'Finanças > Pagamento',
      'Reunião com a equipe segunda às 9h': 'Trabalho > Reunião',
      'Comprei um fone de ouvido ontem': 'Compras > Compra realizada',
      'Assistir o novo filme no cinema sábado': 'Geral > Anotações',
      'Exame de sangue em jejum na quinta': 'Saúde > Exame',
      'Consertar o chuveiro que queimou': 'Casa > Manutenção',
      'Preciso comprar arroz, feijão e tomate no supermercado':
          'Compras > Lista de compras',
      'Comprei arroz, feijão e tomate no supermercado':
          'Compras > Compra realizada',
      'Preciso estudar para a prova de matemática': 'Estudos > Tarefa',
      'Participei de uma reunião para discutir um projeto': 'Trabalho > Reunião',
      'Ligar para minha mãe no domingo': 'Comunicação > Ligação',
      'Jogar futebol com os amigos no sábado': 'Eventos > Evento social',
      'Aniversário do João na sexta': 'Eventos > Aniversário',
      'Levar o carro no mecânico, está fazendo barulho no freio':
          'Transporte > Manutenção',
      'Tomar dipirona de 8 em 8 horas': 'Saúde > Medicamento',
      'Ideia de vídeo sobre receitas rápidas': 'Ideias > Ideia de conteúdo',
      'Comprei arroz no supermercado': 'Compras > Compra realizada',
      'Quero comprar um celular novo': 'Compras > Produto',
      'Estou pesquisando preços de notebooks': 'Compras > Produto',
      'Já adquiri um notebook novo': 'Compras > Compra realizada',
      'Preciso comprar materiais escolares': 'Compras > Lista de compras',
      'Quero conhecer um restaurante japonês que abriu perto de casa':
          'Alimentação > Restaurante',
      'Fazer uma reserva para jantar naquele restaurante italiano':
          'Alimentação > Restaurante',
      'Hoje almocei arroz, feijão, frango e salada': 'Alimentação > Refeição',
      'Preparar um café da manhã reforçado amanhã': 'Alimentação > Refeição',
      'Como fazer um bolo de cenoura com cobertura de chocolate?':
          'Alimentação > Receita',
      'Anotar os ingredientes para preparar uma lasanha no domingo':
          'Alimentação > Receita',
      'Limpar os vidros e passar pano no chão amanhã':
          'Casa > Tarefa doméstica',
      'Preciso organizar o guarda-roupa e trocar os lençóis':
          'Casa > Tarefa doméstica',
      'A torneira da cozinha está vazando e precisa de conserto':
          'Casa > Manutenção',
      'Contratar alguém para pintar a parede do quarto': 'Casa > Manutenção',
      'Quero comprar uma mesa nova para a sala': 'Compras > Produto',
      'A geladeira da cozinha é uma Brastemp de 400 litros':
          'Casa > Item da casa',
      'Estou pesquisando preços de televisões de 55 polegadas':
          'Compras > Produto',
      'Quero comparar as características de dois modelos de notebook':
          'Compras > Produto',
      'Adicionar leite, ovos e café à lista do mercado':
          'Compras > Lista de compras',
      'Quando passar no supermercado, preciso comprar detergente e papel higiênico':
          'Compras > Lista de compras',
      'Hoje comprei um tênis por 250 reais': 'Compras > Compra realizada',
      'Adquiri uma televisão nova durante a promoção':
          'Compras > Compra realizada',
      'Entregar o relatório de programação até quarta-feira': 'Estudos > Tarefa',
      'Resolver os exercícios da lista de cálculo antes da próxima aula':
          'Estudos > Tarefa',
      'A avaliação de Banco de Dados será na próxima segunda-feira':
          'Estudos > Prova',
      'Tenho uma prova de matemática marcada para o dia 20': 'Estudos > Prova',
      'Estou cursando Engenharia de Software neste semestre':
          'Estudos > Disciplina',
      'Meu professor de Banco de Dados é o responsável pela disciplina neste semestre':
          'Estudos > Disciplina',
      'Recebi meu salário referente ao mês de novembro': 'Finanças > Receita',
      'Vou receber 500 reais por um serviço que fiz': 'Finanças > Receita',
      'A conta de energia vence no próximo dia 15': 'Finanças > Pagamento',
      'Preciso pagar a mensalidade da faculdade até sexta-feira':
          'Finanças > Pagamento',
      'Gastei 80 reais com combustível hoje': 'Finanças > Despesa',
      'Paguei 45 reais no almoço de ontem': 'Finanças > Despesa',
      'Criar um aplicativo para organizar os estudos dos universitários':
          'Ideias > Ideias de projeto',
      'Desenvolver uma plataforma para conectar estudantes e empresas':
          'Ideias > Ideias de projeto',
      'Fazer um vídeo mostrando como funciona meu aplicativo':
          'Ideias > Ideia de conteúdo',
      'Criar uma publicação explicando cinco dicas de programação':
          'Ideias > Ideia de conteúdo',
      'Anotar uma ideia que tive enquanto caminhava hoje':
          'Ideias > Ideia geral',
      'Pensei em uma maneira diferente de organizar minhas atividades':
          'Ideias > Ideia geral',
      'Tomar o antibiótico depois do almoço durante sete dias':
          'Saúde > Medicamento',
      'Meu médico recomendou tomar um comprimido antes de dormir':
          'Saúde > Medicamento',
      'Preciso fazer um hemograma completo na próxima semana':
          'Saúde > Exame',
      'Agendar um exame de colesterol e glicemia em jejum': 'Saúde > Exame',
      'Tenho retorno com o dentista na terça-feira às 15h': 'Saúde > Consulta',
      'Marcar uma consulta com o oftalmologista para verificar minha visão':
          'Saúde > Consulta',
      'Estou desenvolvendo um aplicativo usando Flutter': 'Tecnologia > Software',
      'Instalei uma nova versão do sistema operacional no computador':
          'Tecnologia > Software',
      'Meu computador está desligando sozinho durante o uso':
          'Tecnologia > Problema técnico',
      'O aplicativo apresenta um erro sempre que tento fazer login':
          'Tecnologia > Problema técnico',
      'Meu monitor possui resolução de 2560 por 1440 pixels':
          'Tecnologia > Equipamento',
      'Tenho um teclado mecânico conectado ao computador':
          'Tecnologia > Equipamento',
      'Finalizar a documentação do projeto até o final da semana':
          'Trabalho > Tarefa',
      'Enviar a versão atualizada do relatório para meu gerente':
          'Trabalho > Tarefa',
      'Participarei de uma reunião com o setor financeiro amanhã':
          'Trabalho > Reunião',
      'Marcar uma chamada com a equipe para discutir os resultados':
          'Trabalho > Reunião',
      'Estamos desenvolvendo um novo sistema para a empresa':
          'Trabalho > Projeto',
      'O projeto de modernização do sistema começou neste mês':
          'Trabalho > Projeto',
      'Meu carro é um Honda Civic 2022 de cor preta': 'Transporte > Veículo',
      'Anotar a quilometragem atual da minha moto: 18.500 km':
          'Transporte > Veículo',
      'Preciso trocar as pastilhas de freio do carro':
          'Transporte > Manutenção',
      'Fazer a revisão da motocicleta antes de viajar':
          'Transporte > Manutenção',
      'Descobrir qual ônibus passa perto da universidade':
          'Transporte > Transporte público',
      'A linha de metrô que utilizo para ir ao trabalho mudou de horário':
          'Transporte > Transporte público',
      'Planejar uma viagem para Gramado durante as férias de julho':
          'Viagens > Viagem',
      'Vou passar cinco dias em São Paulo no próximo mês': 'Viagens > Viagem',
      'Montar um roteiro para visitar os principais pontos turísticos de Lisboa':
          'Viagens > Roteiro',
      'No segundo dia da viagem quero conhecer dois museus e um parque':
          'Viagens > Roteiro',
      'Reservei um quarto de hotel para o feriado': 'Viagens > Reserva',
      'Comprei as passagens aéreas para minha viagem de janeiro':
          'Viagens > Reserva',
      'Assistir à final do campeonato com meus amigos no domingo':
          'Eventos > Evento social',
      'Hoje vou ao aniversário de um amigo': 'Eventos > Aniversário',
      'Quero começar a praticar violão nas horas vagas': 'Desenvolvimento pessoal > Hábito',
      'Encontrei um lugar muito bonito durante meu passeio':
          'Geral > Anotações',
      'Jogar videogame depois de terminar minhas atividades':
          'Geral > Anotações',
      'Preciso lembrar de conversar com meu vizinho sobre o barulho':
          'Geral > Anotações',
      'Enviei uma mensagem para meu amigo perguntando sobre o fim de semana':
          'Comunicação > Mensagem',
      'Preciso responder a mensagem que recebi ontem':
          'Comunicação > Mensagem',
      'Liguei para minha mãe para saber como ela estava':
          'Comunicação > Ligação',
      'Preciso telefonar para o mecânico para confirmar o horário':
          'Comunicação > Ligação',
      'Recebi um e-mail da faculdade com informações importantes':
          'Comunicação > E-mail',
      'Enviar um e-mail para o professor solicitando o material da aula':
          'Comunicação > E-mail',
      'Levar meu cachorro ao veterinário para verificar uma alergia':
          'Pets > Saúde do pet',
      'Meu gato está com dificuldade para comer e precisa de avaliação veterinária':
          'Pets > Saúde do pet',
      'Comprar ração para meu cachorro': 'Pets > Alimentação do pet',
      'Meu gato precisa de uma alimentação especial':
          'Pets > Alimentação do pet',
      'Dar banho no cachorro no sábado': 'Pets > Cuidados com o pet',
      'Preciso levar meu gato para cortar as unhas': 'Pets > Cuidados com o pet',
      'Meu passaporte vence em agosto de 2028':
          'Documentos > Documento pessoal',
      'Preciso renovar minha carteira de identidade':
          'Documentos > Documento pessoal',
      'Guardar o histórico escolar da faculdade':
          'Documentos > Documento acadêmico',
      'Recebi meu certificado de conclusão do curso':
          'Documentos > Documento acadêmico',
      'Atualizar meu currículo profissional':
          'Documentos > Documento profissional',
      'Recebi o contrato de trabalho para assinar':
          'Documentos > Documento profissional',
      'O aniversário da minha irmã será no próximo sábado':
          'Eventos > Aniversário',
      'Preciso comprar um presente para o aniversário do João':
          'Compras > Produto',
      'Vou participar de uma confraternização com meus amigos':
          'Eventos > Evento social',
      'Fui convidado para um casamento em dezembro':
          'Eventos > Evento social',
      'Participarei de uma feira de tecnologia representando a empresa':
          'Eventos > Evento profissional',
      'Minha empresa organizará uma palestra sobre inovação':
          'Eventos > Evento profissional',
      'Quero conseguir correr cinco quilômetros até o final do ano':
          'Desenvolvimento pessoal > Meta pessoal',
      'Minha meta é ler doze livros durante o próximo ano':
          'Desenvolvimento pessoal > Meta pessoal',
      'Quero criar o hábito de acordar às seis da manhã':
          'Desenvolvimento pessoal > Hábito',
      'Estou tentando praticar exercícios físicos três vezes por semana':
          'Desenvolvimento pessoal > Hábito',
      'Consegui completar minha primeira corrida de dez quilômetros':
          'Desenvolvimento pessoal > Conquista pessoal',
      'Finalmente consegui manter uma rotina de estudos durante um mês inteiro':
          'Desenvolvimento pessoal > Conquista pessoal',
    };

    final embeddings = EmbeddingService();
    if (!await embeddings.modeloExiste()) {
      var ultimo = -1;
      await embeddings.baixarModelo(onProgress: (p) {
        final pct = (p * 100).floor();
        if (pct % 10 == 0 && pct != ultimo) {
          ultimo = pct;
          debugPrint('Download embeddings: $pct%');
        }
      });
    }

    final cronometro = Stopwatch()..start();
    await embeddings.carregar();
    debugPrint('Embeddings: carregado em ${cronometro.elapsedMilliseconds} ms');

    await ClassificadorService().testar(estrutura: estrutura, casos: casos);
  }

  Future<void> _verificarModelo() async {
    try {
      final existe = await _iaService.modeloExiste();

      if (!mounted) return;

      setState(() {
        _modeloExiste = existe;
        _status = existe
            ? 'Modelo encontrado. Pronto para carregar.'
            : 'Modelo ainda não foi baixado.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'Erro ao verificar modelo: $e';
      });
    }
  }

  Future<void> _baixarModelo() async {
    setState(() {
      _baixando = true;
      _progressoDownload = 0;
      _status = 'Baixando modelo...';
      _resposta = '';
    });

    try {
      await _iaService.baixarModelo(
        onProgress: (progresso) {
          if (!mounted) return;

          setState(() {
            _progressoDownload = progresso;
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _modeloExiste = true;
        _status = 'Download concluído!';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'Erro no download: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _baixando = false;
        });
      }
    }
  }

  Future<void> _carregarModelo() async {
    setState(() {
      _carregando = true;
      _progressoCarregamento = 0;
      _status = 'Carregando modelo na memória...';
      _resposta = '';
    });

    try {
      await _iaService.carregarModelo(
        onProgress: (progresso) {
          if (!mounted) return;

          setState(() {
            _progressoCarregamento = progresso;
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _status = 'Modelo carregado! IA pronta para conversar.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'Erro ao carregar modelo: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  Future<void> _gerarResposta() async {
    final mensagem = _mensagemController.text.trim();

    if (mensagem.isEmpty) {
      setState(() {
        _status = 'Digite uma mensagem primeiro.';
      });
      return;
    }

    setState(() {
      _gerando = true;
      _resposta = '';
      _status = 'A IA está gerando uma resposta...';
    });

    try {
      final resposta = await _iaService.gerarResposta(mensagem);

      if (!mounted) return;

      setState(() {
        _resposta = resposta;
        _status = 'Resposta gerada com sucesso!';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'Erro durante a geração: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _gerando = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _mensagemController.dispose();
    _iaService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modeloCarregado = _iaService.modeloCarregado;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Teste da IA local'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.smart_toy_outlined,
                size: 64,
              ),
              const SizedBox(height: 12),

              const Text(
                'Memora - Teste de IA',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Status',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(_status),

              const SizedBox(height: 24),

              ElevatedButton.icon(
                onPressed: _ocupado || _modeloExiste
                    ? null
                    : _baixarModelo,
                icon: const Icon(Icons.download),
                label: const Text('1. Baixar modelo'),
              ),

              if (_baixando) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: _progressoDownload,
                ),
                const SizedBox(height: 6),
                Text(
                  '${(_progressoDownload * 100).toStringAsFixed(1)}%',
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 12),

              ElevatedButton.icon(
                onPressed: _ocupado || !_modeloExiste || modeloCarregado
                    ? null
                    : _carregarModelo,
                icon: const Icon(Icons.memory),
                label: const Text('2. Carregar modelo'),
              ),

              if (_carregando) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: _progressoCarregamento > 0
                      ? _progressoCarregamento
                      : null,
                ),
                const SizedBox(height: 6),
                Text(
                  _progressoCarregamento > 0
                      ? '${(_progressoCarregamento * 100).toStringAsFixed(1)}%'
                      : 'Inicializando...',
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 12),

              if (modeloCarregado)
                const Text(
                  'Modelo carregado e pronto para uso.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),

              const Divider(height: 36),

              const Text(
                '3. Testar a IA',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: _mensagemController,
                enabled: modeloCarregado && !_ocupado,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Digite uma mensagem para a IA...',
                ),
              ),

              const SizedBox(height: 12),

              ElevatedButton.icon(
                onPressed: modeloCarregado && !_ocupado
                    ? _rodarBateria
                    : null,
                icon: const Icon(Icons.send),
                label: const Text('Enviar mensagem'),
              ),

              if (_gerando) ...[
                const SizedBox(height: 16),
                const Center(
                  child: CircularProgressIndicator(),
                ),
              ],

              if (_resposta.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text(
                  'Resposta da IA:',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(_resposta),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
