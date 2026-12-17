import 'package:flutter/material.dart';

class CategoriaIcone {
  // As chaves são persistidas no Supabase; não renomear as já existentes.
  static const Map<String, String> nomes = {
    'geral': 'Lista', 'saude': 'Saúde', 'carrinho_de_compras': 'Compras',
    'livro': 'Livro', 'lampada': 'Ideia', 'dinheiro': 'Dinheiro',
    'casa': 'Casa', 'maleta': 'Trabalho', 'veiculo': 'Veículo',
    'aviao': 'Viagem', 'prato': 'Alimentação', 'televisao': 'Tecnologia',
    'agenda': 'Agenda', 'alvo': 'Objetivo', 'animal': 'Animal',
    'arte': 'Arte', 'auto_awesome': 'Criatividade', 'bicicleta': 'Bicicleta',
    'bolo': 'Aniversário', 'camera': 'Câmera', 'cartao': 'Cartão',
    'checklist': 'Checklist', 'chave': 'Chave', 'codigo': 'Programação',
    'coracao': 'Coração', 'documento': 'Documento', 'email': 'E-mail',
    'esporte': 'Esporte', 'estrela': 'Estrela', 'evento': 'Evento',
    'familia': 'Família', 'filme': 'Filme', 'ferramentas': 'Ferramentas',
    'fone': 'Fone', 'foto': 'Fotografia', 'game': 'Jogos',
    'grafico': 'Gráfico', 'grupo': 'Pessoas', 'ingresso': 'Ingresso',
    'mapa': 'Mapa', 'microfone': 'Microfone', 'musica': 'Música',
    'nuvem': 'Nuvem', 'presente': 'Presente', 'relogio': 'Relógio',
    'roupa': 'Roupas', 'seguranca': 'Segurança', 'telefone': 'Telefone',
    'trofeu': 'Conquista', 'wifi': 'Internet', 'workspaces': 'Projeto',
  };

  static const Map<String, IconData> _icones = {
    'geral': Icons.list, 'saude': Icons.local_hospital,
    'carrinho_de_compras': Icons.shopping_cart, 'livro': Icons.book,
    'lampada': Icons.lightbulb, 'dinheiro': Icons.money, 'casa': Icons.house,
    'maleta': Icons.work, 'veiculo': Icons.fire_truck,
    'aviao': Icons.airplanemode_active, 'prato': Icons.restaurant,
    'televisao': Icons.tv, 'agenda': Icons.calendar_month,
    'alvo': Icons.track_changes, 'animal': Icons.pets, 'arte': Icons.palette,
    'auto_awesome': Icons.auto_awesome, 'bicicleta': Icons.directions_bike,
    'bolo': Icons.cake, 'camera': Icons.camera_alt, 'cartao': Icons.credit_card,
    'checklist': Icons.checklist, 'chave': Icons.key, 'codigo': Icons.code,
    'coracao': Icons.favorite, 'documento': Icons.description,
    'email': Icons.email, 'esporte': Icons.sports_soccer, 'estrela': Icons.star,
    'evento': Icons.event, 'familia': Icons.family_restroom, 'filme': Icons.movie,
    'ferramentas': Icons.build, 'fone': Icons.headphones, 'foto': Icons.photo,
    'game': Icons.sports_esports, 'grafico': Icons.bar_chart, 'grupo': Icons.groups,
    'ingresso': Icons.confirmation_number, 'mapa': Icons.map,
    'microfone': Icons.mic, 'musica': Icons.music_note, 'nuvem': Icons.cloud,
    'presente': Icons.card_giftcard, 'relogio': Icons.access_time,
    'roupa': Icons.checkroom, 'seguranca': Icons.security,
    'telefone': Icons.phone, 'trofeu': Icons.emoji_events,
    'wifi': Icons.wifi, 'workspaces': Icons.workspaces,
  };

  static IconData obter(String? nome) => _icones[nome] ?? Icons.folder;
}
