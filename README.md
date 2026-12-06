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
 



<img width="402" height="469" alt="diagram" src="https://github.com/user-attachments/assets/34c990aa-2b61-4ad0-abc0-943069d31066" /><svg class="light" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 402 469" width="402" height="469" id="m675388__root" data-diagram-type="ascii">
  <style data-mercat-style="universal">.mercat text{font-family:'Google Sans',Roboto,Arial,sans-serif;fill:var(--m-text);dominant-baseline:central}.mercat .m-node .m-shape{fill:var(--m-node-fill);stroke:var(--m-node-stroke);stroke-width:1.5px}.mercat .m-edge .m-path{fill:none;stroke:var(--m-line);stroke-width:1.5px}.mercat .m-group .m-shape{fill:var(--m-group-fill);stroke:var(--m-group-stroke);stroke-width:1px}.mercat .m-group .m-label{fill:var(--m-group-text)}.mercat .m-note .m-shape{fill:var(--m-note-fill);stroke:var(--m-note-stroke);stroke-width:1px}.mercat .m-note .m-label{fill:var(--m-note-text)}.mercat .t-heading{font-size:14px;font-weight:600}.mercat .t-label{font-size:13px;font-weight:500}</style>
  <style data-mercat-style="theme-light">#m675388__root{--m-bg:#ffffff;--m-text:#1f1f1f;--m-line:#545454;--m-node-fill:#f8f9fa;--m-node-stroke:#747775;--m-group-fill:#f8f9fa;--m-group-stroke:#747775;--m-group-text:#1f1f1f;--m-note-fill:#fef9e7;--m-note-stroke:#f39c12;--m-note-text:#1f1f1f}</style>
  <style data-mercat-style="theme-dark">#m675388__root.dark{--m-bg:#1f1f1f;--m-text:#e3e3e3;--m-line:#bfbfbf;--m-node-fill:#2d2e30;--m-node-stroke:#8e918f;--m-group-fill:#2d2e30;--m-group-stroke:#8e918f;--m-group-text:#e3e3e3;--m-note-fill:#69550d;--m-note-stroke:#f39c12;--m-note-text:#e3e3e3}</style>
  <style data-mercat-style="type">#m675388__root .outer-box{fill:var(--m-text);stroke:var(--m-node-stroke);stroke-width:1.75px;fill-opacity:0.06}#m675388__root .rect-pill,#m675388__root .stadium-pill{fill:var(--m-bg);stroke:var(--m-node-stroke);stroke-width:1.5px}#m675388__root .header-text{fill:var(--m-text);font-size:14px;font-weight:600;white-space:pre}#m675388__root .label-text{fill:var(--m-text);font-size:13px;font-weight:500;white-space:pre}#m675388__root .arrow-line,#m675388__root .bus-line{fill:none;stroke:var(--m-line);stroke-width:1.5px;stroke-linecap:round;stroke-linejoin:round}#m675388__root .annotation-text{fill:var(--m-text);font-size:12px;font-weight:500;white-space:pre}</style>
  <style data-mercat-style="diagram">#m675388__root text{font-family:Google Sans Mono, Roboto Mono, monospace}</style>
  <g class="mercat mercat-ascii">
    <defs>
      <marker id="m675388__mk-arrow" refX="9.45" refY="3.4" markerWidth="10.8" markerHeight="6.8" markerUnits="userSpaceOnUse" orient="auto-start-reverse">
        <path d="M 0 0 L 10.8 3.4 L 0 6.8 Z" class="m-marker" fill="var(--m-line)" stroke="none"/>
      </marker>
    </defs>
    <g class="m-group shape outer cluster" id="m675388__group__g0" data-role="group">
      <rect x="23.5" y="102" width="331.5" height="110" class="m-shape outer-box"/>
      <text x="185" y="135" class="m-label t-heading header-text" text-anchor="middle">ESP32-S3-DevKitC-1</text>
    </g>
    <g class="m-node shape outer cluster" id="m675388__node__n1" data-role="step">
      <rect x="15" y="366" width="178.5" height="88" class="m-shape outer-box"/>
      <text x="100" y="399" class="m-label t-heading header-text" text-anchor="middle">DYMO LabelWriter</text>
      <text x="100" y="421" class="m-label t-heading header-text" text-anchor="middle">450</text>
    </g>
    <g class="m-node shape inner" id="m675388__node__n2" data-role="step">
      <rect x="25.5" y="15" width="183" height="20" rx="3" ry="3" class="m-shape rect-pill"/>
      <text x="117" y="25" class="m-label t-label label-text" text-anchor="middle">Antena Wi-Fi 2.4 GHz</text>
    </g>
    <g class="m-node shape inner" id="m675388__node__n3" data-role="step">
      <rect x="52.55" y="59" width="137.4" height="20" rx="10" ry="10" class="m-shape stadium-pill"/>
      <text x="121.25" y="69" class="m-label t-label label-text" text-anchor="middle">Conector IPEX</text>
    </g>
    <g class="m-node shape inner" id="m675388__node__n4" data-role="step">
      <rect x="51" y="169" width="98" height="20" rx="3" ry="3" class="m-shape rect-pill"/>
      <text x="100" y="179" class="m-label t-label label-text" text-anchor="middle">Puerto USB</text>
    </g>
    <g class="m-node shape inner" id="m675388__node__n5" data-role="step">
      <rect x="229.5" y="169" width="98" height="20" rx="3" ry="3" class="m-shape rect-pill"/>
      <text x="278.5" y="179" class="m-label t-label label-text" text-anchor="middle">Puerto COM</text>
    </g>
    <g class="m-node shape inner" id="m675388__node__n6" data-role="step">
      <rect x="18.55" y="235" width="137.4" height="20" rx="10" ry="10" class="m-shape stadium-pill"/>
      <text x="87.25" y="245" class="m-label t-label label-text" text-anchor="middle">Adaptador OTG</text>
    </g>
    <g class="m-node shape inner" id="m675388__node__n7" data-role="step">
      <rect x="207.3" y="235" width="176.4" height="20" rx="10" ry="10" class="m-shape stadium-pill"/>
      <text x="295.5" y="245" class="m-label t-label label-text" text-anchor="middle">Cable USB-C normal</text>
    </g>
    <g class="m-node shape inner" id="m675388__node__n8" data-role="step">
      <rect x="19.6" y="301" width="160.8" height="20" rx="10" ry="10" class="m-shape stadium-pill"/>
      <text x="100" y="311" class="m-label t-label label-text" text-anchor="middle">Cable USB-B DYMO</text>
    </g>
    <g class="m-node shape inner" id="m675388__node__n9" data-role="step">
      <rect x="204" y="301" width="157.5" height="20" rx="3" ry="3" class="m-shape rect-pill"/>
      <text x="282.75" y="311" class="m-label t-label label-text" text-anchor="middle">Cargador 5V / 1A+</text>
    </g>
    <g class="m-node shape inner" id="m675388__node__n10" data-role="step">
      <rect x="229.5" y="389" width="157.5" height="20" rx="3" ry="3" class="m-shape rect-pill"/>
      <text x="308.25" y="399" class="m-label t-label label-text" text-anchor="middle">Transformador 24V</text>
    </g>
    <g class="m-edge" id="m675388__edge__n6__a1__0" data-role="connector">
      <line x1="83" y1="267" x2="107.15" y2="267" class="m-path arrow-line" marker-end="url(#m675388__mk-arrow)"/>
    </g>
    <g class="m-edge" id="m675388__edge__n10__n1__0" data-role="connector">
      <line x1="229.5" y1="399" x2="194.85" y2="399" class="m-path arrow-line" marker-end="url(#m675388__mk-arrow)"/>
    </g>
    <g class="m-edge" id="m675388__edge__n4__n6__0" data-role="connector">
      <line x1="95.75" y1="212" x2="95.75" y2="235" class="m-path bus-line"/>
    </g>
    <g class="m-edge" id="m675388__edge__n6__n8__0" data-role="connector">
      <line x1="95.75" y1="255" x2="95.75" y2="301" class="m-path bus-line"/>
    </g>
    <g class="m-edge" id="m675388__edge__n8__n1__0" data-role="connector">
      <line x1="95.75" y1="321" x2="95.75" y2="364.65" class="m-path arrow-line" marker-end="url(#m675388__mk-arrow)"/>
    </g>
    <g class="m-edge" id="m675388__edge__n2__n3__0" data-role="connector">
      <line x1="112.75" y1="35" x2="112.75" y2="59" class="m-path bus-line"/>
    </g>
    <g class="m-edge" id="m675388__edge__n3__n4__0" data-role="connector">
      <line x1="112.75" y1="79" x2="112.75" y2="102" class="m-path bus-line"/>
    </g>
    <g class="m-edge" id="m675388__edge__n5__n7__0" data-role="connector">
      <line x1="282.75" y1="212" x2="282.75" y2="235" class="m-path bus-line"/>
    </g>
    <g class="m-edge" id="m675388__edge__n7__n9__0" data-role="connector">
      <line x1="282.75" y1="267" x2="282.75" y2="299.65" class="m-path arrow-line" marker-end="url(#m675388__mk-arrow)"/>
    </g>
    <g class="m-node m-note" id="m675388__note__a0" data-role="annotation">
      <text x="32" y="267" class="m-label t-label annotation-text" text-anchor="start">USB-C</text>
    </g>
    <g class="m-node m-note" id="m675388__note__a1" data-role="annotation">
      <text x="117" y="267" class="m-label t-label annotation-text" text-anchor="start">USB-A</text>
    </g>
    <g class="m-node m-note" id="m675388__note__a2" data-role="annotation">
      <text x="202" y="333" class="m-label t-label annotation-text" text-anchor="start">(Enchufe pared 230V)</text>
    </g>
    <g class="m-node m-note" id="m675388__note__a3" data-role="annotation">
      <text x="227.5" y="421" class="m-label t-label annotation-text" text-anchor="start">(Enchufe pared 230V)</text>
    </g>
  </g>
</svg>




<img width="1408" height="768" alt="image_d3d9f122" src="https://github.com/user-attachments/assets/f9b2e292-45e5-401c-98e6-a9f3afcdd204" />




