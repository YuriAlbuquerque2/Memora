import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificacaoService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  
  static Future<void> inicializar() async {
    // Carrega a base de fusos horários.
    tz.initializeTimeZones();

    // Configuração do Android.
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const initializationSettings = InitializationSettings(
      android: androidSettings,
    );

    await _plugin.initialize(
      settings: initializationSettings,
    );

    // Identifica o fuso horário do dispositivo.
    final timezoneInfo = await FlutterTimezone.getLocalTimezone();

    String identificador = timezoneInfo.identifier;

    // Trata identificadores que não existem na base timezone.
    if (identificador == 'GMT' || identificador == 'UTC') {
      identificador = 'America/Fortaleza';
    }

    try {
      tz.setLocalLocation(tz.getLocation(identificador));
    } catch (e) {
      // Fallback caso o identificador não seja reconhecido.
      tz.setLocalLocation(tz.getLocation('America/Fortaleza'));
    }
  }


  static Future<void> solicitarPermissao() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
  }

  static Future<void> agendar({
    required int id,
    required String titulo,
    required String descricao,
    required DateTime dataHora,
  }) async {
    await _plugin.zonedSchedule(
      id: id,
      title: titulo,
      body: descricao,
      scheduledDate: tz.TZDateTime.from(dataHora, tz.local),
       notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'memora_lembretes',
          'Lembretes',
          channelDescription: 'Notificações dos lembretes do Memora',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  static Future<void> cancelar(int id) async {
    await _plugin.cancel(id: id);
  }
}
