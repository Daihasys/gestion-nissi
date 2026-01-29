# Registro de Desarrollo - Proyecto Flutter

Este archivo documenta los cambios, adiciones y actividades relevantes realizadas en el proyecto.

## 07-10-2025

- **INICIO:** Creación de `development_log.md` para iniciar el registro detallado de actividades de desarrollo en el proyecto.
- **FUNCIONALIDAD:** Inicio de la implementación del módulo de "Auditoría".
  - **Objetivo:** Registrar acciones de usuarios (crear, modificar, eliminar, imprimir).
  - **Ubicación:** Se integrará en el módulo de "Registros".
  - **Componentes:**
    - Nueva colección `auditoria` en Firestore.
    - Nuevo servicio `fb_auditoria.dart` para la lógica de negocio.
    - Nueva página `auditoria_page.dart` para la visualización de datos.
    - Integración en los servicios y módulos existentes para registrar las acciones.
- **FUNCIONALIDAD:** Implementación del "Log de Errores".
  - **Objetivo:** Registrar errores ocurridos en la aplicación.
  - **Ubicación:** Se integrará en el módulo de "Registros".
  - **Componentes:**
    - Nueva colección `error_logs` en Firestore.
    - Nuevo servicio `fb_error_logs.dart` para la lógica de registro.
    - Nueva página `error_log_page.dart` para la visualización de errores.
    - Integración en los bloques `try-catch` existentes para capturar y registrar errores.
