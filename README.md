# Examen Final · Reconocimiento con CDP/LLDP y mitigación

> ▶️ **Video de la demostración:** [https://www.youtube.com/watch?v=R5k33nVRy4E](https://www.youtube.com/watch?v=R5k33nVRy4E)

**Estudiante:** Gregorys Morel Duluc · **Matrícula:** 2025-0035 · **Materia:** Seguridad de Redes · **ITLA**

---

## 1. Propósito del laboratorio

**Escenario:** un visitante conectado a un puerto de acceso puede conocer la infraestructura sin autenticarse.

Los switches y routers Cisco anuncian por defecto su información mediante los protocolos de descubrimiento **CDP** (Cisco Discovery Protocol) y **LLDP** (IEEE 802.1AB). Estos anuncios salen también por los puertos de acceso, de modo que cualquiera que conecte un equipo a un puerto libre puede capturarlos y obtener el modelo, la versión de software, la dirección de gestión, el dominio VTP y las VLAN, todo sin credenciales.

El laboratorio demuestra el reconocimiento desde un atacante (Kali Linux), explica para qué sirve cada dato, aplica la mitigación (deshabilitar CDP/LLDP en los puertos de acceso, mantenerlos solo en los enlaces de infraestructura y apagar los puertos sin uso) y comprueba que el visitante ya no recibe nada, con la vecindad entre equipos de red intacta.

> Todo ataque se realizó únicamente dentro de este laboratorio aislado, contra equipos y cuentas de prueba creados por el estudiante.

## 2. Topología

![Diagrama de la topología](img/00-diagrama.png)

![Topología en GNS3](img/01-topologia.png)

| Equipo | Tipo | Función |
|---|---|---|
| R1-2025-0035 | Cisco c7200 | Router / gateway de inter-VLAN (router-on-a-stick) |
| SW1-2025-0035 | Cisco IOSvL2 | Switch de acceso (PC de usuario) |
| SW2-2025-0035 | Cisco IOSvL2 | Switch de acceso (puerto del visitante) |
| PC-USUARIO | VPCS | Usuario legítimo |
| KALI-2025-0035 | Kali Linux (Docker) | Atacante / visitante |

**Enlaces:** R1↔SW1 y SW1↔SW2 son **trunks 802.1Q** (infraestructura). PC-USUARIO y KALI están en **puertos de acceso** de la VLAN 20.

## 3. Tabla de direccionamiento

Direccionamiento basado en la matrícula **2025-0035** (los octetos `20` y `35` se repiten en todas las redes).

| VLAN | Red | Equipo | Interfaz | IP |
|---|---|---|---|---|
| 99 (GESTION) | 10.20.35.0/24 | R1-2025-0035 | Gi0/0.99 | 10.20.35.1 |
| | | SW1-2025-0035 | VLAN 99 | 10.20.35.2 |
| | | SW2-2025-0035 | VLAN 99 | 10.20.35.3 |
| 20 (USUARIOS) | 172.20.35.0/24 | R1-2025-0035 | Gi0/0.20 | 172.20.35.1 |
| | | PC-USUARIO | eth0 | 172.20.35.10 |
| | | KALI-2025-0035 | eth0 | 172.20.35.20 |
| 30 (VOZ) | — | VLAN de voz anunciada en los puertos de acceso | | |

**Puertos de los switches:**

| Switch | Puerto | Rol |
|---|---|---|
| SW1 | Gi0/0 | Trunk a R1 |
| SW1 | Gi0/1 | Trunk a SW2 |
| SW1 | Gi0/2 | Acceso VLAN 20 (PC-USUARIO) |
| SW2 | Gi0/1 | Trunk a SW1 |
| SW2 | Gi0/2 | Acceso VLAN 20 (visitante / Kali) |
| SW1 y SW2 | Gi0/3, Gi1/0–1/3 | Sin uso (apagados) |

## 4. Conectividad base (antes del ataque)

PC-USUARIO alcanza el gateway (172.20.35.1) y la gestión de SW2 (10.20.35.3) por enrutamiento inter-VLAN:

![Conectividad del PC](img/02-pc-conectividad.png)

Kali alcanza el gateway:

![Kali alcanza el router](img/03-kali-ping-router.png)

Vecindad de descubrimiento entre los equipos de red (SW1 ve a SW2 y a R1 por CDP, y a SW2 por LLDP):

![Vecinos de SW1 antes](img/04-sw1-vecinos-antes.png)

![Vecinos de SW2 antes](img/05-sw2-vecinos-antes.png)

## 5. Ataque: captura de los anuncios de descubrimiento

Desde Kali, con `tshark` sobre el puerto de acceso, llegan en vivo los anuncios **CDP** y **LLDP** de `SW2-2025-0035`:

![Captura en vivo](img/06-ataque-captura-vivo.png)

**Datos obtenidos por CDP:**

![Detalle CDP](img/07-ataque-cdp-detalle.png)

**Datos obtenidos por LLDP:**

![Detalle LLDP](img/08-ataque-lldp-detalle.png)

## 6. Evidencia y para qué sirve cada dato

| Dato capturado | Valor obtenido | Para qué ataque posterior sirve |
|---|---|---|
| Device ID / System Name | `SW2-2025-0035` | Identificar el equipo y mapear la topología. |
| Platform / Software Version | `vios_l2`, IOS `15.2` | Buscar vulnerabilidades y exploits de esa versión exacta. |
| Dirección de gestión | `10.20.35.3` | Objetivo para fuerza bruta SSH/Telnet, ataques SNMP o DoS al plano de control; revela la red y la VLAN de gestión. |
| VLAN nativa | `20` | Preparar ataques de VLAN hopping (double tagging sobre la VLAN nativa). |
| VLAN de voz | `30` | Saltar a la VLAN de voz etiquetando tramas con esa VLAN. |
| Dominio VTP | `LAB-2025-0035` | Inyectar actualizaciones VTP falsas para borrar o modificar las VLAN. |
| Port ID | `GigabitEthernet0/2` | Conocer el puerto exacto donde está conectado el atacante. |

## 7. Mitigación

En los puertos de acceso de los dos switches:

```
interface GigabitEthernet0/2
 no cdp enable
 no lldp transmit
 no lldp receive
```

Puertos sin uso apagados:

```
interface range g0/3, g1/0-3
 shutdown
```

**Qué hace cada control:**

- **`no cdp enable` / `no lldp transmit` / `no lldp receive`** en el puerto de acceso: el switch deja de enviar y recibir anuncios de descubrimiento por ese puerto, así que el visitante ya no obtiene información. Se mantienen activos en los trunks (Gi0/0 y Gi0/1), donde los equipos de red sí se necesitan ver entre sí.
- **`shutdown` de los puertos sin uso**: impide que alguien conecte un equipo a un puerto libre y empiece a capturar; un puerto apagado no reenvía nada.

![Mitigación en SW2](img/09-mitigacion-sw2.png)

![Mitigación en SW1](img/10-mitigacion-sw1.png)

## 8. Comprobación (después del ataque)

Se repite la captura desde Kali: **0 paquetes**. El visitante ya no recibe anuncios CDP ni LLDP:

![Kali sin anuncios](img/11-comprobacion-kali-0-paquetes.png)

La vecindad entre los equipos de red sigue intacta: SW1 continúa viendo a SW2 y R1 por CDP, y a SW2 por LLDP, gracias a que los trunks conservan los protocolos:

![Vecindad intacta](img/12-comprobacion-vecinos-intactos.png)

## 9. Archivos del repositorio

```
├── README.md
├── configs/
│   ├── R1-2025-0035.txt
│   ├── SW1-2025-0035.txt
│   └── SW2-2025-0035.txt
├── img/        diagrama y evidencias (antes, ataque, después)
└── scripts/
    └── ataque-kali.sh   comandos de captura usados en Kali
```
