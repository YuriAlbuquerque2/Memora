import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:memora/screens/telainicial.dart';
import 'package:memora/services/notificacao_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:memora/screens/login.dart';
import 'package:memora/screens/cadastro.dart';
import 'package:memora/services/supabase_client.dart';
import 'package:memora/widgets/status_ia_barra.dart';
import 'package:memora/screens/teste_ia_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://yseqvbbrcihjxlgwdhsw.supabase.co',
    publishableKey: 'sb_publishable_1hHOXT3DbrfqJoWVhYumCA_sCeNOrx_',
  );

  await NotificacaoService.inicializar();
  await NotificacaoService.solicitarPermissao();

  // Recupera a preferência de tema salva no dispositivo.
  final preferencias = await SharedPreferences.getInstance();

  final temaSalvo = preferencias.getString('tema');

  ThemeMode temaInicial = ThemeMode.system;

  if (temaSalvo == 'light') {
    temaInicial = ThemeMode.light;
  } else if (temaSalvo == 'dark') {
    temaInicial = ThemeMode.dark;
  }

  runApp(MyApp(temaInicial: temaInicial));
}

class MyApp extends StatefulWidget {
  final ThemeMode temaInicial;

  const MyApp({
    super.key,
    required this.temaInicial,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

  class _MyAppState extends State<MyApp> {
    late ThemeMode _temaAtual;

    @override
    void initState() {
      super.initState();
      _temaAtual = widget.temaInicial;
    }

  // Função para mudar o tema de qualquer lugar do app
  void alterarTema(ThemeMode novoTema) {
    setState(() {
      _temaAtual = novoTema;
    });

    // Salva a preferência no dispositivo.
    SharedPreferences.getInstance().then((preferencias) {
      String valor;

      switch (novoTema) {
        case ThemeMode.light:
          valor = 'light';
          break;

        case ThemeMode.dark:
          valor = 'dark';
          break;

        case ThemeMode.system:
          valor = 'system';
          break;
      }

      preferencias.setString('tema', valor);
    });
  }

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      builder: (context, child) {
        // Acompanha login/logout em tempo real; currentUser sozinho não
        // provoca rebuild do MaterialApp.builder quando a sessão muda.
        return StreamBuilder<AuthState>(
          stream: Supabase.instance.client.auth.onAuthStateChange,
          builder: (context, snapshot) {
            final autenticado =
                Supabase.instance.client.auth.currentUser != null ||
                snapshot.data?.session != null;

            return Stack(
              children: [
                if (child != null)
                  Positioned.fill(
                    bottom: autenticado ? 76 : 0,
                    child: child,
                  ),
                if (autenticado)
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SafeArea(
                      top: false,
                      child: StatusIABarra(),
                    ),
                  ),
              ],
            );
          },
        );
      },
      routes: {
        '/login': (context) => TelaLogin(
          temaSelecionado: _temaAtual,
          aoMudarTema: alterarTema,
        ),

        '/cadastro': (context) => TelaCadastro(
          temaSelecionado: _temaAtual,
          aoMudarTema: alterarTema,
        ),

        '/teste-ia': (context) => const TesteIaScreen(),
      },

      themeMode: _temaAtual,
      theme: ThemeData(
        brightness: Brightness.light,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: Color.fromARGB(255, 46, 37, 58),
        ),
        colorScheme: const ColorScheme.light(
          primary: Color.fromARGB(255, 46, 37, 58),
          surface: Color.fromARGB(255, 240, 232, 213),
        ),
        textTheme: TextTheme(
          bodyLarge: TextStyle(color: Color.fromARGB(255, 46, 37, 58)),
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: Color.fromARGB(255, 240, 232, 213),
        ),
        colorScheme: const ColorScheme.dark(
          primary: Color.fromARGB(255, 240, 232, 213),
          surface: Color.fromARGB(255, 46, 37, 58),
        ),
        textTheme: TextTheme(
          bodyLarge: TextStyle(color: Color.fromARGB(255, 240, 232, 213)),
        ),
      ),
      //home: TelaLogin(temaSelecionado: _temaAtual, aoMudarTema: alterarTema),
      home: supabase.auth.currentUser == null ? TelaLogin(temaSelecionado: _temaAtual, aoMudarTema: alterarTema) : TelaInicial(temaSelecionado: _temaAtual, aoMudarTema: alterarTema),
    );
  }
}
