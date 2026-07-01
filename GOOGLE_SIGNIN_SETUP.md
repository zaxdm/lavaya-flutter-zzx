# Configuración de Google Sign-In para Flutter (SIN Firebase)

## Requisitos previos

¡Listo! Ahora usamos `google_sign_in` directamente, sin Firebase ni `google-services.json`.

## 1. Google Cloud Project

El proyecto ya está configurado con estos Client IDs:

- **Web/Backend**: `608487070231-77pch564he5rh1tvuu07miipg9u614qq.apps.googleusercontent.com`
- **Android**: `608487070231-e5gkv6d5nvq8j7lviglhtqf6lossssxxxxxxxs.googleusercontent.com`

## 2. CONFIGURACIÓN OBLIGATORIA para Android

### Paso 2.1: Añade el SHA-1 en Google Cloud Console (MÁS IMPORTANTE!)

1. Ve a: https://console.cloud.google.com/apis/credentials
2. Selecciona tu proyecto LavaYa
3. Edita el **Client ID de Android**: `608487070231-e5gkv6d5nvq8j7lviglhtqf6lossssxxxxxxxs.googleusercontent.com`
4. Añade tu **SHA-1** (cómo obtenerlo abajo)
5. Asegúrate que el Package Name sea: `com.example.lavaya`
6. **GUARDA LOS CAMBIOS!**

### Paso 2.2: Obtén tu SHA-1

#### OPCIÓN 1: Usando Android Studio (más fácil)
1. Abre tu proyecto en Android Studio
2. Ve a **View > Tool Windows > Gradle
3. Abre **lavaya > android > Tasks > android
4. Haz doble clic en **signingReport**
5. Verás tu SHA-1 en la consola

#### OPCIÓN 2: Usando Flutter
Si tienes Java instalado:
```powershell
# En Windows (busca donde está instalado Java)
# Normalmente: C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe
# O: C:\Program Files\Java\jdk-XX\bin\keytool.exe

keytool -list -v -alias androiddebugkey -keystore "$env:USERPROFILE\.android\debug.keystore" -storepass android -keypass android
```

## 3. Cómo funciona esto (SIN Firebase ni google-services.json

¡El código ya está configurado correctamente!
1. Configuración simple de GoogleSignIn sin serverClientId
2. El paquete google_sign_in se encargará de todo
3. Asegúrate de estar ejecutando la app en un DISPOSITIVO ANDROID (no en Windows/Web)

## 4. Prueba la app

1. Limpia la build y ejecuta:
```bash
cd lavaya
flutter clean
flutter pub get
flutter run
```

## 5. Problemas comunes y soluciones

### UnimplementedError
- **SOLUCIÓN**: Asegúrate de ejecutar la app en un **DISPOSITIVO ANDROID REAL o EMULADOR**. Este error sale si pruebas en Windows/Web.

### Error 12500 / API Error
- **SOLUCIÓN**: El SHA-1 NO está añadido al Client ID de Android en Google Cloud Console

### No abre el selector de cuentas
- **SOLUCIÓN**: Asegúrate de que el Package Name en Google Cloud es `com.example.lavaya` y que tienes el SHA-1 correcto

### Token inválido en el backend
- **SOLUCIÓN**: Asegúrate de que `GOOGLE_CLIENT_ID` en el backend es el Client ID **WEB**

## 🔑 Checklist
- [ ] Estoy ejecutando en un dispositivo/emulador Android
- [ ] He añadido el SHA-1 al Client ID Android en Google Cloud
- [ ] El Package Name en Google Cloud es `com.example.lavaya`
- [ ] He ejecutado `flutter clean && flutter pub get && flutter run`
