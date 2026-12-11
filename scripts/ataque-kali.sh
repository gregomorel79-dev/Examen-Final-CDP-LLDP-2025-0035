#!/bin/sh
# KALI-2025-0035 (172.20.35.20) - visitante en un puerto de acceso.
# Captura pasiva de los anuncios de descubrimiento CDP y LLDP.
# Todo se ejecuta dentro del laboratorio aislado, contra equipos de prueba propios.

# 1. Captura en vivo: los anuncios del switch llegan al puerto del visitante.
tshark -i eth0 -Y "cdp or lldp"

# 2. Guardar el detalle completo durante ~75 s (un ciclo de CDP y varios de LLDP).
timeout 75 tshark -i eth0 -Y "cdp or lldp" -V > /captura.txt 2>/dev/null

# 3. Extraer de CDP: modelo, version, IP de gestion, puerto, VLAN y dominio VTP.
sed -n '/Cisco Discovery Protocol/,/Link Layer Discovery Protocol/p' /captura.txt \
  | grep -iE "Device ID|Software version|Platform|Port ID|Address|VLAN|VTP"

# 4. Extraer de LLDP: nombre, descripcion, direccion de gestion y puerto.
grep -iE "System Name|System Description|Management Address|Port Id|Vlan" /captura.txt | head -20
