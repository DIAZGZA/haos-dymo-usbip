# Home Assistant Add-on: DYMO Wi-Fi Bridge (USB/IP + CUPS)

Conecta una impresora DYMO enchufada a un ESP32-S3 con firmware USB/IP y la expone en Home Assistant OS mediante CUPS.


# 🖨️ DYMO Wi-Fi Bridge para Home Assistant OS (ESP32-S3 + USB/IP + CUPS)

Este proyecto permite convertir cualquier impresora térmica **DYMO LabelWriter** (450, 4XL, 330, 550, etc.) en una impresora de red Wi-Fi totalmente integrada en **Home Assistant OS (HAOS)**, utilizando un microcontrolador **ESP32-S3** como servidor USB/IP y un Add-on en Home Assistant que actúa como cliente USB/IP + servidor de impresión **CUPS**.

---

## 🏗️ Arquitectura del Sistema

```text
[Impresora DYMO] ──(USB)──► [ESP32-S3 (AirUSB / ESPHome)] ──(Wi-Fi TCP:3240)──► [HAOS Add-on (USB/IP + CUPS)] ──(IPP/AirPrint)──► [Home Assistant / PC / Móvil]
```

1. **ESP32-S3 (Servidor):** Ejecuta ESPHome con el componente `airusb`. Lee el puerto USB físico de la impresora y lo expone en la red local a través del protocolo USB/IP (puerto `3240`).
2. **Add-on en HAOS (Cliente + CUPS):** Conecta el dispositivo remoto al kernel de Home Assistant creando un puerto USB virtual (`/dev/usb/lp0`) y levanta un servidor **CUPS** (puerto `631`) con los drivers oficiales de DYMO (`printer-driver-dymo`).

---

## 📋 Requisitos y Materiales Necesarios

### Hardware
* **Placa ESP32-S3** con PSRAM (recomendado: **ESP32-S3-DevKitC-1 N16R8** o **N8R8**, o **ESP32-S3 Super Mini**).
* **Impresora DYMO LabelWriter** (ej. LabelWriter 450) con su fuente de alimentación original.
* **Fuente de alimentación USB de 5V (≥ 1A)** para el ESP32-S3.
* **Cableado USB:**
  * Adaptador USB-C OTG a USB-A hembra (para conectar el cable original de la impresora), **o**
  * Cable USB-B directo conectado a los pines GPIO del ESP32-S3.

### Software
* **Home Assistant OS (HAOS)** (x86_64, Raspberry Pi `aarch64` o `armv7`).
* **ESPHome** (instalado como Add-on en HA o mediante CLI en PC).

---

## 🔌 Paso 1: Cableado y Preparación del ESP32-S3

Aunque la impresora DYMO tiene su propio transformador de corriente, necesita recibir **5V en el pin VBUS** del cable USB para detectar que hay un anfitrión conectado.

### Opción A: Usando el puerto USB-C OTG nativo (DevKitC-1)
1. Alimenta la placa por el puerto etiquetado como **`UART` / `COM`**.
2. **Puente OTG:** Muchas placas DevKitC-1 traen desconectados los 5V hacia el puerto `USB / OTG`. Localiza las dos almohadillas metálicas etiquetadas como **`USB-OTG`** o **`IN-OUT`** y únelas con una gota de estaño.
3. Conecta la impresora DYMO al puerto **`USB / OTG`** mediante un adaptador OTG.

### Opción B: Cableado directo a pines GPIO (Sin soldar en la placa)
Conecta los 4 hilos del cable USB de la impresora directamente a los pines de la placa ESP32-S3:

| Pin USB (Impresora) | Color estándar | Pin en ESP32-S3 |
| :--- | :--- | :--- |
| **VBUS (Pin 1)** | Rojo | **5V** (o `VIN`) |
| **D− (Pin 2)** | Blanco | **GPIO 19** |
| **D+ (Pin 3)** | Verde | **GPIO 20** |
| **GND (Pin 4)** | Negro | **GND** |

> 💡 **Consejo:** Mantén los cables de datos (`GPIO 19` y `GPIO 20`) cortos y trenzados entre sí para evitar interferencias Wi-Fi.

---

## ⚡ Paso 2: Flashear el Firmware en el ESP32-S3

1. Abre el archivo `esphome/esp32s3-dymo.yaml` de este repositorio.
2. Configura tus credenciales Wi-Fi, contraseña OTA y ajusta la **IP estática** (por defecto `192.168.1.100`) para que coincida con tu red local.
   * *Nota:* Si usas un **ESP32-S3 Super Mini**, cambia `mode: octal` por `mode: quad` en la sección `psram:`.
3. Conecta el ESP32-S3 a tu ordenador por el puerto **`UART`** y compila/flashea el firmware por primera vez desde ESPHome.
4. Desconecta el cable del ordenador, alimenta el ESP32-S3 con su cargador de 5V y conecta la impresora DYMO.
5. **Verificación:** Abre en tu navegador `http://192.168.1.100`. En la consola de logs en vivo deberías ver la detección del dispositivo USB con el identificador **`VID: 0922`** (DYMO) y **`PID: 0020`** (LabelWriter 450).
   * *Modo Rescate:* Si el ESP32-S3 pierde la conexión Wi-Fi durante más de 30 segundos, creará automáticamente el punto de acceso **`ESP32-Dymo-Rescate`** (clave: `password1234`) accesible en `http://192.168.4.1`.

---

## 🧩 Paso 3: Instalar el Add-on en Home Assistant OS

1. En Home Assistant, ve a **Ajustes > Complementos > Tienda de complementos**.
2. Pulsa el menú de los **tres puntos (⋮)** arriba a la derecha y selecciona **Repositorios**.
3. Añade la URL de este repositorio:
   ```text
   https://github.com/DIAZGZA/haos-dymo-usbip
   ```
4. Recarga la página, busca **DYMO Wi-Fi Bridge (USB/IP + CUPS)** en la tienda e instálalo.
5. Ve a la pestaña **Configuración** del Add-on y verifica los parámetros:
   * `server_ip`: La IP estática de tu ESP32-S3 (ej. `192.168.1.100`).
   * `bus_id`: `1-1` (valor fijo utilizado por AirUSB).
   * `check_interval`: `15` (segundos entre comprobaciones de reconexión automática).
6. Guarda los cambios e **inicia el Add-on**.
7. Revisa la pestaña **Registro** para confirmar que aparece el mensaje:
   ```text
   ¡Impresora conectada! Puerto virtual creado: -> /dev/usb/lp0
   ```

---

## 🖨️ Paso 4: Añadir y Configurar la Impresora DYMO en CUPS

Una vez que el Add-on está en marcha y ha creado el puerto virtual `/dev/usb/lp0`, debes dar de alta la impresora en el servidor CUPS integrado:

1. Abre tu navegador y entra en la interfaz web de administración de CUPS usando la IP de tu Home Assistant:
   ```text
   http://<IP-DE-HOME-ASSISTANT>:631/admin
   ```
2. Haz clic en el botón **Add Printer** (Añadir impresora).
   * *Nota:* Si el navegador te solicita usuario y contraseña, introduce `root` y tu contraseña de sistema (si el contenedor no tiene contraseña asignada, puedes entrar por consola al contenedor y ejecutar `passwd` o configurar `DefaultAuthType None` en `/etc/cups/cupsd.conf`).
3. En la sección **Local Printers** (Impresoras locales), selecciona tu impresora detectada (aparecerá como **`DYMO LabelWriter 450`**) y pulsa **Continue**.
4. Rellena los datos de identificación:
   * **Name:** `DYMO_LabelWriter_450` *(sin espacios, este será su identificador en la red)*.
   * **Description:** `DYMO LabelWriter 450 WiFi`
   * **Location:** `Oficina / Casa`
   * Marca la casilla **Share This Printer** (Compartir esta impresora) para que sea visible desde Windows, macOS, Android o iOS.
   * Pulsa **Continue**.
5. En la lista de marcas (**Make**), selecciona **DYMO** y pulsa **Continue**.
6. En la lista de modelos (**Model**), selecciona exactamente **`DYMO LabelWriter 450 (en)`** y pulsa **Add Printer**.
7. **Ajustes por defecto (Set Default Options):**
   * **Media Size:** Selecciona el tamaño de tus rollos de etiquetas (por ejemplo, `30252 Address` para etiquetas estándar de dirección o `11354 Multi-Purpose`).
   * **Print Quality / Darkness:** Ajusta la densidad térmica según tus etiquetas (recomendado `Normal` o `Dark`).
   * Pulsa **Set Default Options**.

### Prueba de impresión
1. Dentro de la ficha de la impresora en CUPS (`http://<IP-DE-HOME-ASSISTANT>:631/printers/DYMO_LabelWriter_450`), despliega el menú **Maintenance** (Mantenimiento).
2. Selecciona **Print Test Page** (Imprimir página de prueba). La impresora expulsará una etiqueta de prueba de CUPS al instante.

---

## 🏠 Paso 5: Integración en Home Assistant (Opcional)

Para monitorizar el estado de la impresora (lista, sin papel, sin conexión) o imprimir desde automatizaciones:

1. Ve a **Ajustes > Dispositivos y servicios > Añadir integración**.
2. Busca **Internet Printing Protocol (IPP)**.
3. Introduce los siguientes datos:
   * **Host:** IP de tu Home Assistant (ej. `192.168.1.50`).
   * **Port:** `631`
   * **Base Path:** `printers/DYMO_LabelWriter_450`
   * Deja desmarcada la casilla *SSL*.
4. Pulsa **Enviar** para añadir las entidades de la impresora a tu panel de Home Assistant.

---

## 🛠️ Solución de Problemas Frecuentes

* **El ESP32-S3 no detecta la impresora en sus logs:**
  * Revisa que el puente de 5V (`VBUS`) esté conectado y que los cables `D+` (`GPIO 20`) y `D-` (`GPIO 19`) no estén invertidos.
  * Asegúrate de que la impresora DYMO esté encendida (luz azul fija).
* **El Add-on muestra `Impresora no disponible en 192.168.1.100`:**
  * Verifica que puedes acceder a `http://192.168.1.100` desde tu navegador y que no hay ningún otro PC conectado al puerto `3240` del ESP32 (USB/IP solo permite un cliente conectado simultáneamente).
* **La etiqueta sale cortada o mal alineada:**
  * Entra en `http://<IP-DE-HOME-ASSISTANT>:631/printers/DYMO_LabelWriter_450` > **Administration** > **Set Default Options** y verifica que el tamaño de etiqueta (**Media Size**) coincide con el código impreso en el tubo de cartón de tu rollo DYMO.
 
                     [Antena Wi-Fi 2.4 GHz]
            │
      (Conector IPEX)
            │
  ┌─────────┴───────────────────────────┐
  │       ESP32-S3-DevKitC-1            │
  │                                     │
  │  [Puerto USB]         [Puerto COM]  │
  └───────┬─────────────────────┬───────┘
          │                     │
  (Adaptador OTG)       (Cable USB-C normal)
   USB-C ──► USB-A              │
          │                     ▼
  (Cable USB-B DYMO)   [Cargador 5V / 1A+]
          │            (Enchufe pared 230V)
          ▼
 ┌───────────────────┐
 │ DYMO LabelWriter  │◄── [Transformador 24V]
 │        450        │    (Enchufe pared 230V)
 └───────────────────┘







<img width="1408" height="768" alt="image_d3d9f122" src="https://github.com/user-attachments/assets/f9b2e292-45e5-401c-98e6-a9f3afcdd204" />




