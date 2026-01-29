import 'package:flutter/material.dart';
import '../servicios_fb/fb_clientes.dart';

String? validarNombre(String? value, TextEditingController controller) {
  if (value == null || value.isEmpty) return 'El nombre es obligatorio';

  // Eliminar espacios múltiples y espacios al inicio/final
  String trimmedValue = value.trim().replaceAll(RegExp(r'\s+'), ' ');

  // Verificar límite de palabras
  if (trimmedValue.split(' ').length > 8) {
    return 'El nombre no puede tener más de 8 palabras';
  }

  // Convertir la primera letra de cada palabra a mayúscula
  String formattedValue = trimmedValue.split(' ').map((word) {
    if (word.isNotEmpty) {
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }
    return '';
  }).join(' ');

  // Expresión regular que permite letras, números y símbolos básicos
  final nameRegExp = RegExp(
    r'^[A-ZÁÉÍÓÚÑa-záéíóúñ0-9\s\-&.]+$',
    unicode: true,
  );

  if (!nameRegExp.hasMatch(formattedValue)) {
    return 'El nombre contiene caracteres no permitidos';
  }

  // Actualizar el controlador con el valor formateado
  controller.text = formattedValue;

  return null;
}

String? validarTelefono(String? value) {
  if (value == null || value.isEmpty) {
    return 'El número de contacto es obligatorio';
  }

  // Eliminar espacios para la validación
  final digitsOnly = value.replaceAll(' ', '');

  // Expresión regular para teléfonos móviles (exactamente 11 dígitos)
  final mobileRegExp = RegExp(r'^04(12|14|16|22|24|26)\d{7}$');

  // Expresión regular para teléfonos fijos (exactamente 11 dígitos)
  final landlineRegExp =
      RegExp(r'^02(12|41|51|61|34|35|42|43|44|45|46|59|83|85|94|96)\d{7}$');

  if (digitsOnly.length != 11 ||
      (!mobileRegExp.hasMatch(digitsOnly) &&
          !landlineRegExp.hasMatch(digitsOnly))) {
    return 'Debe ser un móvil (04XX XXX XXXX) \no fijo (02XX XXX XXXX)';
  }

  return null;
}

String? validarCorreo(String? value) {
  if (value == null || value.isEmpty) return 'El correo es obligatorio';
  final emailRegExp = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
  if (!emailRegExp.hasMatch(value)) return 'Correo inválido';
  return null;
}

String? validarCedula(String? value) {
  if (value == null || value.isEmpty) return 'El documento es obligatorio';

  // Validar formato: letra inicial seguida de números
  final cedulaRegExp = RegExp(r'^[VEJGP]\d+$');
  if (!cedulaRegExp.hasMatch(value)) {
    return 'Formato inválido';
  }

  // Validar longitud según el tipo
  final numericPart = value.substring(1);
  switch (value[0]) {
    case 'V':
    case 'E':
      if (numericPart.length < 6 || numericPart.length > 8) {
        return 'La cédula debe tener entre 6 y 8 dígitos';
      }
      break;
    case 'J':
    case 'G':
    case 'P':
      if (numericPart.length != 9) {
        return 'El RIF debe tener 9 dígitos';
      }
      break;
  }

  return null;
}

Future<String?> validarCedulaExistente(
    String? value, BuildContext context) async {
  // Primero validar el formato
  String? formatError = validarCedula(value);
  if (formatError != null) {
    return formatError;
  }

  if (value == null || value.isEmpty) return null;

  try {
    if (await existeCliente(value)) {
      return 'Ya existe un cliente con esta identificación';
    }
  } catch (e) {
    debugPrint('Error al validar existencia: $e');
  }

  return null;
}
