#!/command/with-contenv bashio

SERVER_IP=$(bashio::config 'server_ip')
BUS_ID=$(bashio::config 'bus_id')
INTERVAL=$(bashio::config 'check_interval')

bashio::log.info "Iniciando puente USB/IP + CUPS hacia ESP32-S3 (${SERVER_IP})..."

modprobe vhci-hcd 2>/dev/null || true

if [ ! -d "/sys/devices/platform/vhci_hcd.0" ]; then
    bashio::log.fatal "El kernel de HAOS no soporta vhci_hcd."
    exit 1
fi

/usr/sbin/cupsd
bashio::log.info "Servidor CUPS iniciado en el puerto 631."

attach_printer() {
    bashio::log.info "Conectando impresora DYMO desde ${SERVER_IP} (Bus: ${BUS_ID})..."
    if usbip attach -r "${SERVER_IP}" -b "${BUS_ID}"; then
        bashio::log.info "¡Impresora conectada! Puerto virtual creado:"
        sleep 2
        ls -l /dev/usb/lp* 2>/dev/null | while read -r dev; do bashio::log.info "  -> $dev"; done
    else
        bashio::log.warning "Impresora no disponible en ${SERVER_IP}. Reintentando en ${INTERVAL}s..."
    fi
}

cleanup() {
    bashio::log.info "Cerrando conexiones USB/IP..."
    for port in $(usbip port | grep -oE 'Port [0-9]+' | awk '{print $2}'); do
        usbip detach -p "$port" 2>/dev/null
    done
    exit 0
}
trap cleanup SIGTERM SIGINT

while true; do
    if ! usbip port | grep -q "${SERVER_IP}"; then
        attach_printer
    fi
    sleep "${INTERVAL}"
done
