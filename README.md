# 🏢 Servicios Nissi - Sistema de Gestión Empresarial

<p align="center">
  <img src="assets/logo_negro.png" alt="Servicios Nissi Logo" width="200"/>
</p>

Aplicación multiplataforma para la gestión integral de operaciones empresariales: servicios técnicos, facturación, clientes, inventario de activos y más.

## 📋 Problema que Resuelve

Las pequeñas y medianas empresas de servicios técnicos enfrentan desafíos significativos:
- **Gestión manual** de clientes y servicios que genera pérdida de información
- **Facturación desorganizada** sin trazabilidad ni historial
- **Falta de control** sobre activos y mantenimientos programados
- **Ausencia de métricas** para la toma de decisiones

**Servicios Nissi** centraliza todas estas operaciones en una solución accesible y fácil de usar.

## ✨ Funcionalidades Principales

| Módulo | Descripción |
|--------|-------------|
| 👥 **Clientes** | Registro completo y gestión de cartera de clientes |
| 🔧 **Servicios** | Control de servicios activos, historial e informes técnicos |
| 🧾 **Facturación** | Generación de facturas con impresión térmica Bluetooth |
| 💰 **Presupuestos** | Creación y seguimiento de cotizaciones |
| 📦 **Bienes** | Inventario de activos con control de mantenimiento programado |
| 📍 **Localidades** | Geolocalización con mapas interactivos |
| 👤 **Usuarios** | Sistema de roles y permisos granulares |
| 📊 **Auditoría** | Registro completo de acciones y log de errores |
| 💾 **Respaldos** | Backups automáticos con restauración de datos |

## 🛠️ Stack Tecnológico

### Frontend
![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)

### Backend & Database
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![Firestore](https://img.shields.io/badge/Firestore-FF6F00?style=for-the-badge&logo=firebase&logoColor=white)

### Plataformas Soportadas
![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)
![iOS](https://img.shields.io/badge/iOS-000000?style=for-the-badge&logo=ios&logoColor=white)
![Windows](https://img.shields.io/badge/Windows-0078D6?style=for-the-badge&logo=windows&logoColor=white)
![macOS](https://img.shields.io/badge/macOS-000000?style=for-the-badge&logo=apple&logoColor=white)

## 🚀 Características Destacadas

- **🖨️ Impresión Bluetooth** - Tickets en impresoras térmicas portátiles
- **📱 QR Codes** - Generación de códigos QR para identificación rápida
- **🗺️ Mapas Interactivos** - Geolocalización de localidades con Flutter Map
- **📄 Generación PDF** - Exportación de reportes e informes
- **🔐 Autenticación Segura** - Firebase Auth con bloqueo de cuentas
- **☁️ Sincronización Cloud** - Datos en tiempo real con Firestore

## 📁 Estructura del Proyecto

```
lib/
├── main.dart                 # Punto de entrada de la aplicación
├── firebase_options.dart     # Configuración de Firebase
├── paginas/                  # Pantallas de la aplicación
│   ├── Facturacion/         # Módulo de facturación
│   ├── clientes/            # Gestión de clientes
│   ├── servicios/           # Control de servicios
│   ├── bienes/              # Inventario de activos
│   ├── presupuesto/         # Cotizaciones
│   ├── Localidad/           # Geolocalización
│   └── registros/           # Auditoría y logs
├── servicios_fb/            # Servicios de Firebase (CRUD)
├── utils/                   # Utilidades y helpers
└── widgets/                 # Componentes reutilizables
```

## 🔧 Instalación

### Prerrequisitos
- Flutter SDK (^3.5.0)
- Cuenta de Firebase
- Android Studio / VS Code

### Pasos

1. **Clonar el repositorio**
```bash
git clone https://github.com/TU_USUARIO/gestion-nissi.git
cd gestion-nissi
```

2. **Instalar dependencias**
```bash
flutter pub get
```

3. **Configurar Firebase**
   - Crear proyecto en [Firebase Console](https://console.firebase.google.com/)
   - Agregar `google-services.json` (Android)
   - Agregar `GoogleService-Info.plist` (iOS)

4. **Ejecutar la aplicación**
```bash
flutter run
```

## 📱 Capturas de Pantalla

<!-- Agrega capturas de pantalla aquí -->
*Próximamente...*

## 👨‍💻 Autor

**Josue Acosta**  
Ingeniero Informático | Desarrollador Full Stack

[![LinkedIn](https://img.shields.io/badge/LinkedIn-0077B5?style=for-the-badge&logo=linkedin&logoColor=white)](https://linkedin.com/in/tu-perfil)
[![GitHub](https://img.shields.io/badge/GitHub-100000?style=for-the-badge&logo=github&logoColor=white)](https://github.com/tu-usuario)

## 📄 Licencia

Este proyecto es de código abierto bajo la licencia MIT.

---

<p align="center">
  Desarrollado con ❤️ usando Flutter
</p>
