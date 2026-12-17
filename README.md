# Memora

**Registre, organize e encontre suas memórias com o auxílio da inteligência artificial.**

Memora é um aplicativo desenvolvido para facilitar o registro e a organização de informações do cotidiano. A proposta é permitir que o usuário registre suas ideias, tarefas, estudos, compras e outras informações sem precisar se preocupar inicialmente com a organização de cada registro.

Com o auxílio de inteligência artificial, o aplicativo analisa o conteúdo informado, sugere sua classificação e auxilia na identificação de informações relevantes, tornando o processo de registro mais simples e intuitivo.

## Funcionalidades

- **Registro de memórias:** criação de registros a partir de descrições em texto.
- **Classificação automática:** identificação de categorias e tipos adequados para cada registro.
- **Sugestão de informações:** utilização de inteligência artificial para auxiliar na identificação e no preenchimento de campos relevantes.
- **Organização personalizada:** possibilidade de trabalhar com categorias e tipos configuráveis.
- **Registros recentes:** acesso rápido às informações adicionadas recentemente.
- **Configurações de IA:** controle sobre recursos como classificação automática e sugestão de campos.

## Inteligência artificial

Um dos principais diferenciais do Memora é a utilização de modelos de inteligência artificial executados localmente no dispositivo.

O aplicativo utiliza dois componentes com responsabilidades distintas:

### Classificação por embeddings

A classificação automática utiliza o **EmbeddingGemma 300M**, na versão quantizada Q8_0, para transformar o conteúdo dos registros em representações vetoriais.

O sistema compara essas representações com as descrições das categorias e dos tipos cadastrados, utilizando similaridade de cosseno para identificar a opção mais adequada.

As representações das opções são reutilizadas enquanto a estrutura de categorias e tipos permanecer inalterada, evitando cálculos desnecessários.

### Extração de informações

O Memora também utiliza um modelo da família **Qwen** para auxiliar na extração de informações estruturadas a partir do texto registrado.

Esse processo é independente da classificação por embeddings: enquanto o classificador identifica a categoria e o tipo, o modelo Qwen auxilia na identificação de informações específicas que podem preencher os campos do registro.

### Processamento local

Os modelos são preparados e executados no próprio dispositivo. Isso permite que os recursos de inteligência artificial sejam utilizados sem depender de uma chamada remota a um serviço de IA para cada classificação ou extração.

O aplicativo também oferece configurações para desativar determinados recursos automáticos.

## Tecnologias utilizadas

| Tecnologia | Utilização |
|---|---|
| Flutter | Desenvolvimento da aplicação |
| Dart | Linguagem de programação |
| Supabase | Infraestrutura de backend e dados |
| EmbeddingGemma 300M Q8_0 | Classificação semântica por embeddings |
| Qwen | Extração de informações estruturadas |
| Integração nativa Android/JNI | Execução dos modelos de IA no dispositivo |

## Arquitetura de IA

O processamento de inteligência artificial é dividido em componentes com responsabilidades específicas:

- **EmbeddingService:** responsável pelo carregamento e disponibilização do modelo de embeddings.
- **ClassificadorService:** responsável por gerar e comparar embeddings para identificar categorias e tipos.
- **IaService:** participa do fluxo de preparação e utilização do modelo de linguagem.
- **TelaRegistro:** integra os recursos de IA ao processo de criação de registros.

Essa separação permite que a classificação e a extração de informações sejam executadas de maneira independente.

## Requisitos

Para executar o projeto em ambiente de desenvolvimento, são necessários:

- Flutter SDK.
- Dart SDK compatível com a versão do Flutter utilizada.
- Android SDK e ferramentas de compilação Android.
- JDK 21.
- Acesso às configurações necessárias do projeto Supabase.

Os modelos de inteligência artificial precisam estar disponíveis no dispositivo para que os respectivos recursos possam ser utilizados.

## Executando o projeto

1. Clone este repositório:

   ```bash
   git clone https://github.com/YuriAlbuquerque2/Memora.git
   ```

2. Entre no diretório do projeto:

   ```bash
   cd Memora
   ```

3. Instale as dependências:

   ```bash
   flutter pub get
   ```

4. Configure as credenciais e demais parâmetros necessários para a integração com o Supabase, conforme a configuração utilizada pelo projeto.

5. Verifique se o ambiente Flutter está configurado corretamente:

   ```bash
   flutter doctor
   ```

6. Execute o aplicativo em um dispositivo ou emulador compatível:

   ```bash
   flutter run
   ```

> **Observação:** as credenciais e configurações privadas não devem ser publicadas no repositório. Utilize a configuração apropriada para o ambiente de desenvolvimento.

## Versão

**Versão atual: 1.0.0**

A versão 1.0.0 representa a primeira versão estável do Memora, reunindo os recursos de registro e organização de informações, classificação automática e extração de dados com auxílio de inteligência artificial.

Consulte a seção [Releases](https://github.com/YuriAlbuquerque2/Memora/releases) para acessar as versões publicadas do aplicativo.


**_Este projeto foi desenvolvido inicialmente como trabalho da disciplina de Análise e Projeto de Sistemas da minha graduação em Ciência da Computação no IFCE Campus Maracanaú_**
