import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'dart:async'; // Importar para Zone.current.handleUncaughtError
import 'dart:ui'; // Importar para PlatformDispatcher

import '../../paginas/Facturacion/factura/factura.dart';
import '../../paginas/Facturacion/facturacion.dart';
import '../../paginas/Historial/historial.dart';
import '../../paginas/Localidad/localidad.dart';
import '../../paginas/Localidad/seleccion_localidad.dart';
import '../../paginas/bienes/bienes.dart';
import '../../paginas/bienes/tipos_bienes/tipo_bien.dart';
import '../../paginas/clientes/clientes.dart';
import '../../paginas/login.dart';
import '../../paginas/presupuesto/presupuesto_forma.dart';
import '../../paginas/principal.dart';
import '../../paginas/registros.dart';
import '../../paginas/servicios/Tipo_Servicio/tipo_servicio.dart';
import '../../paginas/servicios/servicios.dart';
import '../../paginas/usuarios.dart';
import '../../paginas/servicios/historial_informes_page.dart';
import '../../paginas/backup_page.dart';
import 'firebase_options.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:servicios_nissi/servicios_fb/fb_error_logs.dart';

final FbErrorLogs _errorLogsService = FbErrorLogs();

void main() async {
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    if (kDebugMode) {
      await FirebaseAppCheck.instance.activate(
        androidProvider: AndroidProvider.debug,
      );
    } else {
      await FirebaseAppCheck.instance.activate(
        androidProvider: AndroidProvider.playIntegrity,
      );
    }

    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // --- Configuración del manejador global de errores ---
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      _logError(
        errorType: 'FlutterError',
        errorMessage: details.exception.toString(),
        stackTrace: details.stack.toString(),
        context: details.library ?? 'Flutter Framework',
      );
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      _logError(
        errorType: 'Unhandled Dart Error',
        errorMessage: error.toString(),
        stackTrace: stack.toString(),
        context: 'Dart VM',
      );
      return true; // Indica que el error ha sido manejado
    };
    // --- Fin de la configuración del manejador global de errores ---

    runApp(const MyApp());
  }, (error, stack) {
    // Este es el catch del runZonedGuarded
    // Captura errores que ocurren dentro de la zona, pero fuera del framework Flutter
    _logError(
      errorType: 'Unhandled Zone Error',
      errorMessage: error.toString(),
      stackTrace: stack.toString(),
      context: 'Main Function - runZonedGuarded',
    );
    // No se llama a runApp aquí, ya que el error ocurrió dentro de la zona
    // y runApp ya se habría llamado o fallado.
  });
}

Future<void> _logError(
    {required String errorType,
    required String errorMessage,
    String? stackTrace,
    String? context}) async {
  String? userId;
  String? userName;

  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      userId = user.uid;
      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      userName = userDoc.data()?['nombre'] as String?;
    }
  } catch (e) {
    // If we can't get user data, continue with null values
    userId = null;
    userName = null;
  }

  await _errorLogsService.logError(
    errorType: errorType,
    errorMessage: errorMessage,
    stackTrace: stackTrace,
    context: context,
    userId: userId,
    userName: userName,
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Servicios Nissi',
      theme: ThemeData(
        primaryColor: const Color(0xFF33425B),
        colorScheme: ColorScheme.fromSwatch().copyWith(
          primary: const Color(0xFF33425B),
          secondary: const Color(0xFFF33535),
        ),
        scaffoldBackgroundColor: const Color(0xFFD8E9F0),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Color(0xFF29252C)),
          bodyMedium: TextStyle(color: Color(0xFF29252C)),
        ),
        buttonTheme: const ButtonThemeData(
          buttonColor: Color(0xFF33425B),
          textTheme: ButtonTextTheme.primary,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF33425B),
            foregroundColor: const Color(0xFFD8E9F0),
          ),
        ),
      ),
      initialRoute: '/login',
      supportedLocales: const [
        Locale('es', 'ES'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      locale: const Locale('es', 'ES'),
      routes: {
        '/login': (context) => const LoginPage(),
        '/principal': (context) => const PrincipalPage(),
        '/clientes': (context) => const ClientePage(),
        '/bienes': (context) => const Bienes(),
        '/localidad': (context) => const Localidades(),
        '/selectLocation': (context) => const SelectLocationPage(),
        '/tipoBien': (context) => const TiposBienes(),
        '/addTipoServicio': (context) => const ManageServiceTypesPage(),
        '/presupuestos': (context) => const ServiciosPage(),
        '/addPresupuesto': (context) => const BudgetForm(),
        '/registros': (context) => const RegistrosPage(),
        '/usuarios': (context) => const UsuariosPage(),
        '/historial': (context) => HistorialPage(),
        '/recibos': (context) => const FacturacionPage(),
        '/recibo': (context) => const FacturaPage(),
        '/historial_servicios': (context) => HistorialInformesPage(
              bienId: ModalRoute.of(context)!.settings.arguments as String,
              clienteId: ModalRoute.of(context)!.settings.arguments as String,
            ),
        '/backup': (context) => const BackupPage(),
      },
    );
  }
}
