import '../../paginas/crear_usuario.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../paginas/principal.dart'; // Asegúrate de importar la página principal
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../servicios_fb/fb_account_locks.dart';

// Define el nuevo color azul
const Color customBlue = Color(0xFF33425B);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State createState() {
    return _LoginState();
  }
}

class _LoginState extends State<LoginPage> {
  late String email, password, error;
  bool _isLoading = false; // nuevo estado de carga
  bool _rememberMe = false; // estado para el checkbox "Recordarme"
  String _appVersion = ''; // versión de la aplicación
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Constantes para el sistema de restricción de login
  static const int MAX_LOGIN_ATTEMPTS = 5;
  static const int LOCKOUT_DURATION_HOURS = 6;

  @override
  void initState() {
    super.initState();
    error = '';
    _loadAppVersion();
    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // Logo fijo en la parte superior
          Positioned(
            top: 60,
            left: 0,
            right: 0,
            child: Center(
              child: ClipOval(
                child: Image.asset(
                  'assets/icon.png',
                  height: 200,
                  width: 200,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          // Contenido del formulario
          SafeArea(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height -
                      MediaQuery.of(context).padding.top -
                      MediaQuery.of(context).padding.bottom,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 280), // Espacio para el logo
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        "Inicio de sesión",
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                    ),
                    if (error.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 8.0),
                        child: Container(
                          padding: const EdgeInsets.all(12.0),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border:
                                Border.all(color: Colors.redAccent, width: 1),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline,
                                  color: Colors.redAccent, size: 24),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  error,
                                  style: const TextStyle(
                                    color: Colors.redAccent,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: formulario(),
                    ),
                    butonLogin(),
                    nuevoAqui(),
                    recuperarContrasena(),
                    const SizedBox(height: 20), // Espacio al final
                  ],
                ),
              ),
            ),
          ),

          // Overlay de carga con spinner
          if (_isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black54,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeWidth: 3.0,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Iniciando sesión...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      // Agregar pie de página con autor y versión
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Desarrollado por Josue Acosta',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _appVersion.isNotEmpty ? 'Versión $_appVersion' : '',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget nuevoAqui() {
    return Row(
      mainAxisSize: MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "¿Nuevo aquí?",
          style: TextStyle(color: Theme.of(context).colorScheme.primary),
        ),
        TextButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const CreateUserPage()),
            );
          },
          child: Text(
            "Registrarse",
            style: TextStyle(color: Theme.of(context).colorScheme.secondary),
          ),
        ),
      ],
    );
  }

  Widget recuperarContrasena() {
    return TextButton(
      onPressed: () {
        _showRecoveryDialog();
      },
      child: Text(
        "¿Olvidaste tu contraseña?",
        style: TextStyle(color: Theme.of(context).colorScheme.secondary),
      ),
    );
  }

  void _showRecoveryDialog() {
    final TextEditingController emailController = TextEditingController();
    String dialogError = '';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              title: Column(
                children: [
                  Icon(
                    Icons.lock_reset,
                    size: 50,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Recuperar Contraseña',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Ingresa tu correo electrónico y te enviaremos las instrucciones para restablecer tu contraseña.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: emailController,
                    decoration: InputDecoration(
                      labelText: 'Correo electrónico',
                      labelStyle: TextStyle(
                          color: Theme.of(context).colorScheme.primary),
                      prefixIcon: Icon(Icons.email,
                          color: Theme.of(context).colorScheme.primary),
                      fillColor: Colors.grey[200],
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2.0,
                        ),
                      ),
                    ),
                  ),
                  if (dialogError.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        dialogError,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Cancelar',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.secondary),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () async {
                          String email = emailController.text.trim();
                          if (email.isEmpty) {
                            setDialogState(() {
                              dialogError =
                                  'Por favor, ingresa tu correo electrónico.';
                            });
                            return;
                          }

                          // Validación básica del formato del correo
                          if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                              .hasMatch(email)) {
                            setDialogState(() {
                              dialogError =
                                  'Por favor, ingresa un correo electrónico válido.';
                            });
                            return;
                          }

                          try {
                            await _resetPassword(email);
                            if (mounted) {
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Se han enviado las instrucciones de recuperación a $email',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  backgroundColor: Colors.green,
                                  duration: const Duration(seconds: 4),
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() {
                              dialogError =
                                  'No se pudo enviar el correo de recuperación. Verifica la dirección e intenta nuevamente.';
                            });
                          }
                        },
                        child: const Text(
                          'Enviar',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _resetPassword(String email) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'invalid-email':
          errorMessage = 'El formato del correo electrónico no es válido.';
          break;
        case 'user-not-found':
          errorMessage =
              'No existe una cuenta asociada a este correo electrónico.';
          break;
        case 'too-many-requests':
          errorMessage = 'Demasiados intentos. Por favor, intenta más tarde.';
          break;
        case 'operation-not-allowed':
          errorMessage =
              'La recuperación de contraseña está deshabilitada temporalmente.';
          break;
        default:
          errorMessage =
              'Ha ocurrido un error. Por favor, intenta nuevamente más tarde.';
      }
      throw Exception(errorMessage);
    }
  }

  Widget formulario() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          buildEmail(),
          const Padding(padding: EdgeInsets.only(top: 12)),
          buildPassword(),
          const Padding(padding: EdgeInsets.only(top: 16)),
          buildRememberMe(),
        ],
      ),
    );
  }

  Widget buildEmail() {
    return TextFormField(
      controller: _emailController,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        labelText: "Correo",
        labelStyle: const TextStyle(color: Colors.black54),
        floatingLabelStyle:
            TextStyle(color: Theme.of(context).colorScheme.primary),
        prefixIcon:
            Icon(Icons.email, color: Theme.of(context).colorScheme.primary),
        filled: true,
        fillColor: Colors.grey[200],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
              color: Theme.of(context).colorScheme.primary, width: 2.0),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.redAccent, width: 2.0),
        ),
      ),
      keyboardType: TextInputType.emailAddress,
      onSaved: (String? value) {
        email = value!;
      },
      validator: (value) {
        if (value!.isEmpty) {
          return "Este campo es obligatorio";
        }
        return null;
      },
    );
  }

  Widget buildPassword() {
    return TextFormField(
      controller: _passwordController,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        labelText: "Contraseña",
        labelStyle: const TextStyle(color: Colors.black54),
        floatingLabelStyle:
            TextStyle(color: Theme.of(context).colorScheme.primary),
        prefixIcon:
            Icon(Icons.lock, color: Theme.of(context).colorScheme.primary),
        filled: true,
        fillColor: Colors.grey[200],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
              color: Theme.of(context).colorScheme.primary, width: 2.0),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.redAccent, width: 2.0),
        ),
      ),
      obscureText: true,
      validator: (value) {
        if (value!.isEmpty) {
          return "Este campo es obligatorio";
        }
        return null;
      },
      onSaved: (String? value) {
        password = value!;
      },
    );
  }

  Widget buildRememberMe() {
    return Row(
      children: [
        Checkbox(
          value: _rememberMe,
          onChanged: (bool? value) {
            setState(() {
              _rememberMe = value ?? false;
            });
          },
          activeColor: Theme.of(context).colorScheme.primary,
        ),
        Text(
          "Recordarme",
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget butonLogin() {
    return FractionallySizedBox(
      widthFactor: 0.6,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Theme.of(context).colorScheme.primary),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        onPressed: _isLoading
            ? null
            : () async {
                setState(() {
                  error = '';
                });

                if (!_formKey.currentState!.validate()) return;

                _formKey.currentState!.save();

                // Verificar si la cuenta está bloqueada antes de intentar login
                bool isLocked = await _isAccountLocked(email);
                if (isLocked) {
                  setState(() {
                    error =
                        "Limite de intentos excedido.\nPor seguridad, el acceso ha sido bloqueado.\nContacte a un administrador para resolver el problema.";
                  });
                  return;
                }

                // activar state de carga para mostrar overlay y desactivar botón
                setState(() {
                  _isLoading = true;
                });

                UserCredential? credenciales = await login(email, password);

                // Si credenciales son null -> inicio fallido; mostramos error y dejamos la animación
                // El overlay se cerrará aquí después de una pequeña pausa para que el usuario vea el logo
                if (credenciales == null || credenciales.user == null) {
                  // Mantener el logo por 1.2s adicional antes de ocultarlo (mejora UX)
                  await Future.delayed(const Duration(milliseconds: 1200));
                  if (mounted) {
                    setState(() {
                      _isLoading = false;
                    });
                  }
                  return;
                }

                // Si llegó aquí, hubo credenciales; verificar email
                if (!credenciales.user!.emailVerified) {
                  if (mounted) {
                    setState(() {
                      error = "Debes verificar tu correo antes de acceder.";
                      _isLoading = false;
                    });
                  }
                  return;
                }

                // Inicio exitoso: resetear intentos fallidos y navegar
                await _resetFailedAttempts(email);

                if (mounted) {
                  setState(() {
                    _isLoading = false;
                  });

                  // Guardar credenciales si "Recordarme" está marcado
                  if (_rememberMe) {
                    await _saveCredentials(email, password);
                  } else {
                    await _clearCredentials();
                  }

                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const PrincipalPage()),
                    (Route<dynamic> route) => false,
                  );
                }
              },
        child: const Text(
          "Entrar",
          style: TextStyle(
            fontSize: 18,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Future<UserCredential?> login(String email, String password) async {
    String errorMessage = '';
    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      // Verificar si el usuario está aprobado
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(userCredential.user!.uid)
          .get();

      if (!userDoc.exists ||
          !(userDoc.data() as Map<String, dynamic>)['aprobado']) {
        setState(() {
          error =
              'Tu cuenta está pendiente de aprobación por un administrador.';
        });
        await FirebaseAuth.instance.signOut();
        // Incrementar intentos fallidos
        await _incrementFailedAttempts(email);
        return null;
      }

      return userCredential;
    } on FirebaseAuthException catch (error) {
      debugPrint('Error de Firebase: ${error.code}');

      switch (error.code) {
        case 'invalid-email':
          errorMessage = 'El formato del correo electrónico no es válido.';
          break;
        case 'too-many-requests':
          errorMessage =
              'Has realizado demasiados intentos. Por favor, espera unos minutos antes de intentar nuevamente.';
          break;
        case 'invalid-credential':
          errorMessage =
              'La contraseña ingresada es incorrecta. Por favor, verifica tus credenciales.';
          break;
        case 'user-not-found':
          errorMessage =
              'No existe una cuenta asociada a este correo electrónico.';
          break;
        case 'user-disabled':
          errorMessage =
              'Esta cuenta ha sido deshabilitada. Contacta al administrador para más información.';
          break;
        case 'network-request-failed':
          errorMessage =
              'Error de conexión. Verifica tu conexión a internet e intenta nuevamente.';
          break;
        case 'operation-not-allowed':
          errorMessage =
              'El inicio de sesión con correo y contraseña no está habilitado. Contacta al administrador.';
          break;
        default:
          errorMessage =
              'Ha ocurrido un error inesperado. Por favor, intenta nuevamente más tarde.';
      }
    }

    // Incrementar intentos fallidos
    await _incrementFailedAttempts(email);

    // Verificar si se alcanzó el límite después de incrementar
    int attempts = await _getFailedAttempts(email);
    if (attempts >= MAX_LOGIN_ATTEMPTS) {
      errorMessage =
          "Limite de intentos excedido.\nPor seguridad, el acceso ha sido bloqueado.\nContacte a un administrador para resolver el problema.";
    }

    setState(() {
      error = errorMessage;
    });

    return null;
  }

  // Método para cargar la versión de la aplicación
  Future<void> _loadAppVersion() async {
    try {
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = packageInfo.version;
      });
    } catch (e) {
      debugPrint('Error cargando versión de la app: $e');
    }
  }

  // Método para cargar credenciales guardadas
  Future<void> _loadSavedCredentials() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? savedEmail = prefs.getString('saved_email');
      String? savedPassword = prefs.getString('saved_password');
      bool rememberMe = prefs.getBool('remember_me') ?? false;

      if (rememberMe) {
        setState(() {
          _emailController.text = savedEmail ?? '';
          _passwordController.text = savedPassword ?? '';
          _rememberMe = true;
        });
      }
    } catch (e) {
      debugPrint('Error cargando credenciales: $e');
    }
  }

  // Método para guardar credenciales
  Future<void> _saveCredentials(String email, String password) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_email', email);
      await prefs.setString('saved_password', password);
      await prefs.setBool('remember_me', true);
    } catch (e) {
      debugPrint('Error guardando credenciales: $e');
    }
  }

  // Método para limpiar credenciales guardadas
  Future<void> _clearCredentials() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove('saved_email');
      await prefs.remove('saved_password');
      await prefs.setBool('remember_me', false);
    } catch (e) {
      debugPrint('Error limpiando credenciales: $e');
    }
  }

  // Métodos para gestión de intentos de login fallidos

  // Obtener el número de intentos fallidos para un email
  Future<int> _getFailedAttempts(String email) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String key = 'failed_attempts_${email.toLowerCase()}';
      return prefs.getInt(key) ?? 0;
    } catch (e) {
      debugPrint('Error obteniendo intentos fallidos: $e');
      return 0;
    }
  }

  // Incrementar el contador de intentos fallidos
  Future<void> _incrementFailedAttempts(String email) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String key = 'failed_attempts_${email.toLowerCase()}';
      String timestampKey = 'failed_attempts_timestamp_${email.toLowerCase()}';
      int currentAttempts = await _getFailedAttempts(email);
      int newAttempts = currentAttempts + 1;
      await prefs.setInt(key, newAttempts);
      // Guardar timestamp del último intento fallido
      await prefs.setInt(timestampKey, DateTime.now().millisecondsSinceEpoch);
      debugPrint('Intentos fallidos para $email: $newAttempts');

      // Si alcanzó el límite, crear registro en Firestore
      if (newAttempts >= MAX_LOGIN_ATTEMPTS) {
        // Obtener nombre de usuario si existe
        String? userName;
        String? userId;
        try {
          final userQuery = await FirebaseFirestore.instance
              .collection('usuarios')
              .where('email', isEqualTo: email.toLowerCase())
              .limit(1)
              .get();
          if (userQuery.docs.isNotEmpty) {
            final userData = userQuery.docs.first;
            userName = userData.data()['nombre'];
            userId = userData.id;
          }
        } catch (e) {
          debugPrint('Error obteniendo datos de usuario: $e');
        }

        await createAccountLock(email, userId: userId, userName: userName);
      }
    } catch (e) {
      debugPrint('Error incrementando intentos fallidos: $e');
    }
  }

  // Resetear el contador de intentos fallidos (tras login exitoso)
  Future<void> _resetFailedAttempts(String email) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String key = 'failed_attempts_${email.toLowerCase()}';
      String timestampKey = 'failed_attempts_timestamp_${email.toLowerCase()}';
      await prefs.remove(key);
      await prefs.remove(timestampKey);

      // También eliminar de Firestore si existe
      await removeAccountLock(email);

      debugPrint('Intentos fallidos reseteados para $email');
    } catch (e) {
      debugPrint('Error reseteando intentos fallidos: $e');
    }
  }

  // Verificar si la cuenta está bloqueada
  Future<bool> _isAccountLocked(String email) async {
    // Primero verificar en Firestore (fuente de verdad para administradores)
    bool lockedInFirestore = await isAccountLockedInFirestore(email);
    if (lockedInFirestore) {
      return true;
    }

    // Si no está en Firestore pero sí local, limpiar local
    int attempts = await _getFailedAttempts(email);
    if (attempts >= MAX_LOGIN_ATTEMPTS) {
      // Limpiar bloqueo local si no existe en Firestore
      await _resetFailedAttempts(email);
      return false;
    }

    // Si no ha alcanzado el límite, no está bloqueada
    if (attempts < MAX_LOGIN_ATTEMPTS) {
      return false;
    }

    // Si alcanzó el límite, verificar si han pasado 6 horas
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String timestampKey = 'failed_attempts_timestamp_${email.toLowerCase()}';
      int? lastAttemptTimestamp = prefs.getInt(timestampKey);

      if (lastAttemptTimestamp != null) {
        DateTime lastAttempt =
            DateTime.fromMillisecondsSinceEpoch(lastAttemptTimestamp);
        DateTime now = DateTime.now();
        Duration elapsed = now.difference(lastAttempt);

        // Si han pasado 6 horas o más, auto-resetear
        if (elapsed.inHours >= LOCKOUT_DURATION_HOURS) {
          await _resetFailedAttempts(email);
          debugPrint(
              'Auto-reset de intentos fallidos para $email después de ${elapsed.inHours} horas');
          return false;
        }
      }
    } catch (e) {
      debugPrint('Error verificando timestamp de bloqueo: $e');
    }

    return true;
  }
}
