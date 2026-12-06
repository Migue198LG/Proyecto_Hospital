# Acceso a la red del hospital

Estado: nota de investigación, 2026-10-21; nota sobre D-122 agregada el 2026-11-30. No es una decisión: informa D-41 y la pregunta pendiente P-10; no se elige proveedor, stack, servidor de base de datos ni infraestructura.

Esta nota estudia cómo podría aplicarse la regla de que las funciones protegidas del personal operan solo en sitio, dentro de la red del hospital, y qué supone y cuesta cada opción. Los nombres de productos son ejemplos tomados de documentación oficial, nunca selecciones. Un número entre corchetes, como [3], remite a la tabla de fuentes; los enunciados sin número son análisis propio de esta nota. Nada de lo descrito aquí está implementado, y las recomendaciones son propuestas.

## Resumen del requisito

| Elemento | Estatus | Fundamento |
| --- | --- | --- |
| El acceso de recepcionista, cajero y administrador, y las funciones clínicas de consultorio del doctor (datos del paciente y datos clínicos, historial médico, registro de la consulta, recetas), funcionan solo mientras el usuario está conectado físicamente dentro de la red del hospital | Confirmado | D-03/D-09, precisadas por D-41; RNF-03; RN-21 |
| Esas funciones no son accesibles desde fuera mediante acceso remoto, escritorio remoto ni una VPN de acceso remoto; una VPN no prueba la presencia física | Confirmado | D-41 |
| Las funciones para pacientes siguen accesibles desde Internet con autenticación y autorización | Confirmado | D-41 |
| La autenticación y la autorización por rol se aplican en el servidor en cada página y en cada solicitud a la API; la posición en la red nunca concede un permiso por sí misma | Confirmado | RNF-04; RN-21; D-41 |
| Una lista de direcciones IP permitidas, cuando se usa, contiene las direcciones de la propia red del hospital, nunca un conjunto compartido de direcciones de una VPN remota | Confirmado | D-41 |
| Diseño de producción, proveedor, topología, stack, servidor de base de datos, política de red para las funciones no clínicas del doctor (agenda, perfil, solicitudes de cancelación; resuelta por D-122, 2026-11-30: solo en sitio) y comportamiento cuando se pierde la conexión | Pendiente | P-10 |

RNF-03, RNF-11 y RN-21 se alinearon con D-41 en sus documentos propietarios el 2026-10-21; esta nota no los define ni los cambia.

## Por qué una VPN no prueba la presencia

Una VPN de acceso remoto existe para extender una red privada a personas que están en otro lugar. Microsoft describe la conexión de punto a sitio de Azure como una que permite conectarse a la red virtual desde una ubicación remota, como una conferencia o el hogar [17]; AWS Client VPN permite acceder a los recursos desde cualquier ubicación [22]; NIST SP 800-46 Rev. 2 trata las tecnologías de acceso remoto que se usan para trabajar desde ubicaciones externas [2]. Una vez conectado, el dispositivo remoto tiene una dirección dentro de la red privada, de modo que una verificación que solo pregunta "¿la solicitud viene de una dirección del hospital?" lo admite. NIST SP 800-207 establece que la confianza cero no concede confianza implícita basada únicamente en la ubicación física o de red [1]. Por lo tanto, la posición en la red es una condición adicional a la autenticación y la autorización, nunca su sustituto, y el diseño debe garantizar que las direcciones aceptadas solo puedan pertenecer a dispositivos que estén en sitio.

### Riesgos que el diseño debe evitar

| Riesgo | Por qué anula una verificación de presencia en sitio | Respuesta de diseño |
| --- | --- | --- |
| La propia VPN de acceso remoto o el servicio de escritorio remoto del hospital | Los clientes VPN de túnel completo y las sesiones de escritorio remoto hacia una computadora en sitio salen por la dirección pública del hospital y pueden estar en subredes internas, por lo que parecen estar en sitio | Ningún conjunto de direcciones de una VPN de acceso remoto debe tener ruta hacia la aplicación del personal; ese conjunto se asigna a su propia subred, se niega en el firewall y en la verificación del servidor, y sale por otra dirección pública; no se permite escritorio remoto desde fuera hacia las estaciones de trabajo del personal |
| Wi-Fi de invitados o de pacientes que comparte la dirección de salida | En una aplicación hospedada, todo dispositivo invitado parece provenir del hospital | Separar el segmento del personal (VLAN, SSID del personal) del Wi-Fi de invitados y enviar el tráfico de invitados por otra dirección pública o línea; nunca permitir en la lista una dirección que use el tráfico de invitados |
| Wi-Fi del personal alcanzable fuera de los muros | La cobertura de radio puede llegar al estacionamiento o a edificios vecinos | El Wi-Fi del personal usa autenticación por usuario o por dispositivo (IEEE 802.1X [29]) y la cobertura se revisa en sitio; el hospital decide si sus terrenos cuentan como presencia en sitio |
| Encabezados de reenvío falsificables | Un cliente puede enviar su propio `X-Forwarded-For`; si el servidor es accesible directamente, ninguna parte de esa lista es confiable [3]; RFC 7239 indica que no se puede confiar en que `Forwarded` sea correcto [4] | Usar la dirección del par TCP salvo que sea un proxy de confianza configurado, y en ese caso tomar la entrada más a la derecha que no haya agregado un proxy de confianza (lista de proxies de confianza o número de saltos) [3][5][6]; bloquear el acceso directo al origen para que no se pueda evitar el proxy [10] |
| NAT y direcciones del proveedor de Internet compartidas o cambiantes | El NAT de operador comparte una dirección IPv4 pública entre varios suscriptores [7]; una dirección dinámica puede cambiar y luego pertenecer a otra persona | Permitir solo direcciones estáticas asignadas en exclusiva al hospital y confirmadas por el proveedor de Internet; volver a verificar tras cualquier cambio de proveedor o de línea de respaldo; nunca incluir rangos de un operador, de una nube o de un proveedor de VPN |
| IPv6 | Un cliente de doble pila puede llegar por IPv6 cuando solo se registró la salida IPv4; los equipos generan direcciones temporales aleatorias que cambian con el tiempo [8] | Registrar el prefijo IPv6 del hospital, nunca direcciones individuales de equipos, o publicar el punto de entrada del personal solo en IPv4; algunos servicios guardan las entradas IPv4 e IPv6 en conjuntos separados [13] |
| Exposición de DNS y certificados | Los registros DNS son públicos [10] y los certificados TLS de confianza pública se registran en bitácoras públicas de solo anexado de Certificate Transparency [9], de modo que el nombre del servidor del personal se puede descubrir | Ocultar no es un control; preferir DNS solo interno para un nombre interno del personal y apoyarse en las verificaciones de red y del servidor |
| Exposición directa de la base de datos | Un SQL Server accesible públicamente evita todos los controles de la aplicación | La base de datos acepta conexiones solo de los servidores de aplicación en direcciones privadas y nunca se publica en Internet; en un servicio administrado, deshabilitar el acceso de red público deja solo los puntos de conexión privados [32] |
| Puntos de entrada alternos | Los sitios de administración, los puntos de conexión privados o las sondas de salud pueden evitar una regla: Azure mantiene reglas separadas para el sitio principal y el sitio de herramientas avanzadas, y el tráfico de un punto de conexión privado no está sujeto a las restricciones de acceso [11] | Inventariar cada punto de entrada y aplicar denegación predeterminada a cada uno |

## Comparación de opciones

| Opción | Cómo se aplica "solo en sitio" | Supuestos principales | Ventajas y desventajas principales | Costo indicativo |
| --- | --- | --- | --- | --- |
| A. Aplicación del personal local, solo en la LAN | La aplicación del personal tiene solo direcciones internas; las reglas de firewall y VLAN admiten solo los segmentos del personal | El hospital aloja y opera servidores; los segmentos del personal y de invitados están separados | La garantía de alcance más fuerte; el hospital asume operación, respaldos, actualizaciones y disponibilidad; el portal de pacientes necesita su propia exposición pública | Equipo, energía y tiempo del personal, sin cuantificar; los firewalls de código abierto no cobran licencia [27][28] |
| B. Aplicación hospedada con lista de direcciones de salida del hospital | Una regla en el borde y una verificación en el servidor admiten solo las direcciones públicas estáticas del hospital | Direcciones estáticas usadas solo por el segmento del personal; el tráfico de acceso remoto y de invitados sale por otras direcciones; se conoce la cadena de proxies | Rápida de agregar; depende de direcciones que controla el proveedor de Internet; el origen no debe ser accesible evitando el borde | Las reglas en el borde suelen estar incluidas en la plataforma [12][16]; el costo de la dirección estática del proveedor de Internet es desconocido |
| C. VPN de sitio a sitio hacia una red privada en la nube | La aplicación del personal escucha solo en direcciones privadas alcanzables por el túnel desde la puerta de enlace del hospital | El hospital tiene una puerta de enlace compatible con IPsec; ninguna VPN de acceso remoto tiene ruta hacia la aplicación del personal | Sin punto de entrada público para el personal; una puerta de enlace y un túnel más que operar y pagar | Cargos por hora de puerta de enlace o de túnel (ver Costos) |
| D. Exposición separada con control por ruta | Un punto de entrada público para pacientes y uno privado para el personal; el mismo backend verifica la posición en la red en cada ruta y API protegidas | La clasificación de rutas está completa y actualizada | Necesaria en A–C cuando un solo backend atiende a ambos públicos; una ruta mal clasificada expone una función | Esfuerzo de diseño y de pruebas |

### Opción A: aplicación del personal local, solo en la LAN

La aplicación del personal y la base de datos se ejecutan en servidores del hospital con direcciones internas; no existe nombre DNS público, reenvío de puertos ni regla NAT hacia ellos. El firewall permite que las VLAN del personal (recepción, caja, administración, consultorios) lleguen a la aplicación del personal y niega el Wi-Fi de invitados, cualquier conjunto de direcciones de VPN de acceso remoto y los demás segmentos. El control de acceso a la red basado en puertos de IEEE 802.1X [29] puede restringir los puertos cableados y el Wi-Fi del personal a usuarios o dispositivos autenticados, de modo que conectar un dispositivo en una toma de la sala de espera no lo coloca en el segmento del personal. La aplicación sigue verificando la dirección de origen contra las subredes del personal configuradas y confía en encabezados de reenvío solo si provienen del proxy inverso interno. Si el portal de pacientes comparte el backend, se publica mediante un proxy inverso separado que expone solo rutas de pacientes (opción D).

Por configurar y verificar en el hospital: el plan de VLAN y direccionamiento, las reglas de firewall y su denegación predeterminada, la ausencia de reenvío de puertos, el aislamiento o la ausencia de VPN de acceso remoto y de escritorio remoto, el aislamiento de invitados, la base de datos en un segmento de servidores accesible solo desde los servidores de aplicación, los respaldos, y la energía y la protección física de los servidores.

### Opción B: aplicación hospedada con lista de direcciones de salida del hospital

La aplicación se ejecuta en una plataforma de hospedaje, y las rutas del personal aceptan solo solicitudes cuyo origen real sea una de las direcciones públicas estáticas del hospital. Controles de borde habituales, solo como ejemplos: las restricciones de acceso de Azure App Service aceptan reglas IPv4 e IPv6 de permitir y negar, niegan el tráfico no coincidente en cuanto existe una regla y mantienen un conjunto de reglas separado para el sitio de herramientas avanzadas [11]; los grupos de seguridad de AWS funcionan como firewall virtual sin cargo adicional [12], y los conjuntos de IP de AWS WAF contienen rangos CIDR IPv4 o IPv6 [13]; Google Cloud Armor admite reglas de lista de permitidos y de denegados IPv4 e IPv6 con una regla predeterminada cuya acción es negar salvo que se cambie [15]; las reglas de acceso por IP de Cloudflare están disponibles en todos los planes, y Cloudflare recomienda usar en su lugar reglas personalizadas con listas de IP [16].

La regla en el borde no basta por sí sola, porque un borde puede evitarse o configurarse mal. El servidor repite la verificación en cada solicitud protegida con la misma lista configurada y obtiene la dirección del cliente como se describe en la tabla de riesgos. Una regla de borde que compara un encabezado de reenvío hereda la debilidad de ese encabezado: AWS advierte que los atacantes pueden alterar su contenido [14], por lo que es preferible comparar la dirección de origen de la propia conexión. El origen acepta tráfico solo de su borde [10].

Por configurar y verificar en el hospital: que el proveedor de Internet confirme por escrito que las direcciones son estáticas y exclusivas del hospital (sin NAT de operador); que el Wi-Fi de invitados y cualquier VPN de acceso remoto salgan por otras direcciones; que se conozcan las líneas de respaldo y sus direcciones; y que exista un procedimiento para actualizar la lista cuando cambie una dirección. Si alguna VPN de acceso remoto sale por una dirección de la lista, esta opción no es válida hasta corregirlo.

### Opción C: VPN de sitio a sitio hacia una red privada en la nube

Un túnel IPsec de sitio a sitio une la puerta de enlace del hospital con una red privada en la nube, y la aplicación del personal escucha allí solo en direcciones privadas (balanceador de carga interno o punto de conexión privado), sin punto de entrada público para el personal. Ejemplos: conexiones de sitio a sitio de Azure VPN Gateway [17]; AWS Site-to-Site VPN, donde cada conexión incluye dos túneles [20]; Google Cloud HA VPN, que solo admite conectividad de sitio a sitio y no admite escenarios de cliente a puerta de enlace [23]; o una puerta de enlace autoadministrada con strongSwan [26] o WireGuard [25], por ejemplo en pfSense [27] u OPNsense [28]. Cuando el túnel transporta las direcciones internas del hospital sin NAT, la verificación del servidor puede listar las propias subredes del personal, lo que excluye el Wi-Fi de invitados aunque comparta la dirección pública del hospital.

#### Productos de acceso remoto que no son aceptables

Los mismos proveedores ofrecen productos de acceso remoto: punto a sitio de Azure [17], AWS Client VPN [22], redes en malla o superpuestas que conectan dispositivos entre redes distintas [30] y servicios de acceso de confianza cero que autentican a cada usuario por identidad y contexto [31]. Están hechos para funcionar donde se encuentre el usuario, por lo que ninguno puede tener ruta hacia funciones protegidas ni figurar en una lista de direcciones permitidas para ellas conforme a D-41. Si el área de TI del hospital necesita alguna vía externa para administrar servidores es una pregunta de producción separada (P-10); si existe, no debe tener ruta hacia funciones protegidas y sus direcciones deben excluirse de toda lista de direcciones permitidas.

### Opción D: exposición separada con control por ruta

Un backend publica dos puntos de entrada: un nombre de servidor público para el portal y las API de pacientes, y un nombre privado o con lista de direcciones permitidas para las funciones del personal. Una clasificación de rutas en la configuración marca cada página y API como de paciente, protegida o del sistema, y las rutas sin clasificar se niegan de forma predeterminada. La verificación de red se ejecuta en cada solicitud protegida, incluidas las llamadas directas a la API, las solicitudes de autoguardado de la consulta (D-30), las descargas y las solicitudes en segundo plano, no solo al cargar páginas; RNF-03 ya exige rechazar solicitudes directas a la API. Como la verificación se repite en cada solicitud, una sesión abierta en sitio deja de funcionar para las funciones protegidas en cuanto sus solicitudes llegan desde fuera, por ejemplo cuando una computadora portátil cambia al punto de acceso de un celular. El inicio de sesión compartido de RF-01 requiere una definición de diseño: RNF-11 informa hoy la falta de acceso de red después de verificar la credencial, lo que permitiría a alguien externo probar contraseñas del personal; como los identificadores del personal y los correos de pacientes tienen formatos distintos, el servidor podría rechazar un identificador del personal que llega desde fuera antes de buscar la cuenta, sin revelar si existe. Esa elección queda registrada como pendiente en P-10. Desde D-122 (2026-11-30) la agenda, el perfil y las solicitudes de cancelación del doctor son solo en sitio, como las funciones clínicas.

## Enfoque para la demostración académica

Estatus: Propuesto. Es una demostración en clase del acceso solo desde la red del hospital, no un diseño de producción, y todavía depende de la elección del stack y del hospedaje (P-10).

1. Red sustituta: la red del laboratorio, o un enrutador dedicado en el salón, representa la red del hospital. El día de la demostración se registra su subred privada (aplicación en la LAN) o su dirección pública de salida (aplicación hospedada). Si la dirección pública del laboratorio la comparte todo el campus, todos en el campus cuentan como presentes en sitio durante la demostración; debe decirse al presentarla.
2. Configuración, nunca fija en el código: una lista de direcciones permitidas en notación CIDR (por ejemplo, `192.168.50.0/24` para la LAN del laboratorio, o la dirección pública medida como `/32`); una configuración de proxies de confianza que liste solo las direcciones del proxy de la plataforma o el número de saltos, como describen la documentación de ASP.NET Core [5] y la de Express [6]; y la clasificación de rutas de la opción D.
3. Middleware en el servidor para cada página y API protegidas, en este orden: obtener la dirección del cliente (el par TCP salvo que sea un proxy de confianza; si lo es, la entrada reenviada no confiable más a la derecha); rechazar una dirección fuera de la lista con HTTP 403 y el mensaje "Disponible solo desde la red del hospital", sin leer datos del personal ni clínicos; después autenticar; después autorizar por rol. Las rutas de pacientes omiten la verificación de red, pero conservan la autenticación y la autorización.
4. Variante hospedada: una regla opcional en el borde con la misma lista muestra la defensa en profundidad. Variante solo en la LAN (sin costo de hospedaje): el portal de pacientes no puede mostrarse desde Internet, por lo que el rechazo se demuestra desde una segunda subred si el enrutador la admite, o cambiando la lista configurada.
5. Guion de pruebas, registrado como texto (red, cuenta, solicitud, código de respuesta):

| Caso | Red | Cuenta | Solicitud | Resultado esperado |
| --- | --- | --- | --- | --- |
| Personal en sitio | Red del laboratorio | Recepcionista | Página de recepción y su API | Permitido |
| Personal fuera de sitio | Punto de acceso del celular (datos móviles) | Recepcionista | La misma página | Rechazado con "Disponible solo desde la red del hospital" |
| Llamada directa a la API fuera de sitio | Punto de acceso del celular | Cajero | Una API de ventas llamada directamente | HTTP 403, sin datos |
| Encabezado falsificado | Punto de acceso del celular | Doctor | API clínica con `X-Forwarded-For` igual a la dirección del laboratorio | Rechazado |
| Portal de pacientes | Punto de acceso del celular | Paciente | Citas del paciente | Permitido |
| La red no concede nada | Red del laboratorio | Paciente | Una API del personal | Rechazado por la autorización por rol |
| La sesión sale del sitio | Laboratorio y luego punto de acceso | Doctor | Siguiente autoguardado después de cambiar de red | Rechazado; la consulta muestra un guardado fallido (D-30) |

6. Límites: la demostración muestra que la verificación del servidor funciona en un entorno. No prueba la topología de un hospital, el aislamiento de las VPN de acceso remoto, el manejo de IPv6 ni la estabilidad de las direcciones del proveedor de Internet.

## Diseño de producción (sin decidir)

Estatus: Pendiente (P-10). Un hospital real tendría que decidir y verificar al menos lo siguiente; esta nota no elige ninguna de estas opciones.

1. Dónde se ejecutan la aplicación del personal y la base de datos SQL Server (opción A, B o C) y cómo se expone el portal de pacientes (opción D).
2. Qué segmentos cuentan como red del hospital (VLAN cableadas del personal, Wi-Fi del personal, consultorios) y cuáles se excluyen (Wi-Fi de invitados, conjuntos de acceso remoto, puertas de enlace de escritorio remoto, enlaces con terceros).
3. Si el hospital tiene direcciones IPv4 estáticas y un prefijo IPv6 exclusivos, cuántas líneas y direcciones de respaldo existen, y si el tráfico de invitados las comparte.
4. Si hoy existe alguna VPN de acceso remoto o escritorio remoto, y cómo se mantiene alejada de las funciones protegidas.
5. Qué proxies, balanceadores de carga o CDN están delante de la aplicación, cuáles son de confianza, y cómo se bloquea el acceso directo al origen y a la base de datos.
6. La política de IPv6 para el punto de entrada del personal, y DNS interno o público para el nombre del servidor del personal.
7. La política de red para la agenda, el perfil y las solicitudes de cancelación del doctor (*resuelta por D-122, 2026-11-30: solo en sitio*).
8. El comportamiento cuando un dispositivo sale de la red del hospital durante una operación: el autoguardado falla de forma visible y el cierre sigue bloqueado (D-30); las reglas de expiración de sesión y de cierre de sesión siguen pendientes.
9. Si los intentos rechazados fuera de sitio en rutas protegidas se registran en la bitácora de auditoría, y con qué datos.
10. Verificación: una prueba externa desde redes ajenas antes de la puesta en marcha y después de cada cambio de red, una revisión periódica de la lista de direcciones permitidas y un inventario de cada punto de entrada.
11. La normativa mexicana aplicable a la información de salud y a los datos personales; esta nota no la investigó.

## Costos

Las cifras provienen de páginas oficiales o de la API oficial de precios el 2026-10-21, son precios de lista al público en USD salvo que se indique otra cosa, excluyen impuestos, descuentos y transferencia de datos, y pueden cambiar. Las cifras mensuales se derivan como precio por hora por 730 horas, la convención que indica la página de precios de Azure [18].

| Concepto | Cifra oficial | Salvedades | Fuente |
| --- | --- | --- | --- |
| Azure VPN Gateway, VpnGw1AZ | USD 0.21 por hora de puerta de enlace en Mexico Central, East US y South Central US (unos USD 153 al mes, derivado); el precio de referencia no USD de la API es MXN 3.7495 por hora | Los túneles de sitio a sitio 1 a 10 están incluidos; las conexiones adicionales se miden a USD 0.015 por hora; la salida hacia el hospital se cobra a la tarifa de transferencia de datos a Internet [17]; Microsoft indica que VpnGw1–5 sin redundancia de zona no deben usarse para crear nuevas puertas de enlace VPN [17] | [18][19] |
| Azure VPN Gateway, Basic | USD 0.036 por hora de puerta de enlace (mismas regiones) | 100 Mbps, sin BGP, sin redundancia de zona [17] | [19] |
| AWS Site-to-Site VPN | USD 0.05 por hora de conexión para una conexión de 1.25 Gbps en US East (Ohio) (unos USD 36.50 al mes, derivado); cada conexión incluye dos túneles [20] | Otras regiones pueden variar; la transferencia de datos de salida se cobra con las tarifas de EC2 | [21] |
| Google Cloud HA VPN | USD 0.05 por hora de túnel con la ubicación predeterminada de la página (Iowa, us-central1); la configuración de disponibilidad de 99.99% requiere dos túneles (unos USD 73 al mes, derivado) | El precio de México (northamerica-south1) no fue legible en la página consultada; la salida hacia una puerta de enlace fuera de Google se cobra a la tarifa de transferencia de datos a Internet; una IP externa sin uso tiene cargo | [24] |
| Software de puerta de enlace autoadministrada | Sin costo de licencia: componentes de kernel de WireGuard con GPLv2 [25]; strongSwan con GPLv2 y licencias comerciales disponibles [26]; pfSense, descrito como una distribución personalizada de FreeBSD gratuita y de código abierto, repositorio con Apache 2.0 [27]; núcleo de OPNsense con licencia BSD de 2 cláusulas [28] | No incluye equipo, máquinas virtuales en la nube, soporte ni tiempo del personal, que no se cotizaron | [25]–[28] |
| Funciones de lista de direcciones permitidas en el borde | Grupos de seguridad de AWS: sin cargo adicional [12]; reglas de acceso por IP de Cloudflare disponibles en los planes Free, Pro, Business y Enterprise [16] | No se revisaron los precios de las restricciones de acceso de Azure ni de Google Cloud Armor | [12][16] |
| Dirección estática del proveedor de Internet | Desconocida | Depende del proveedor; el hospital debe solicitar una cotización, incluida una dirección separada para el tráfico de invitados si se necesita | — |

## Fuentes

Todas las fuentes se consultaron el 2026-10-21. Las páginas de proveedores se citan solo por lo que dicen de sus propios productos.

| # | Título | Editor | URL | Consultada | Respalda |
| --- | --- | --- | --- | --- | --- |
| 1 | SP 800-207, Zero Trust Architecture | NIST | https://csrc.nist.gov/pubs/sp/800/207/final | 2026-10-21 | Sin confianza implícita por la ubicación física o de red |
| 2 | SP 800-46 Rev. 2, Guide to Enterprise Telework, Remote Access, and BYOD Security | NIST | https://csrc.nist.gov/pubs/sp/800/46/r2/final | 2026-10-21 | El acceso remoto sirve para trabajar desde ubicaciones externas |
| 3 | X-Forwarded-For | MDN Web Docs (Mozilla) | https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/X-Forwarded-For | 2026-10-21 | Falsificación del encabezado; número o lista de proxies de confianza; selección por la derecha |
| 4 | RFC 7239, Forwarded HTTP Extension | IETF | https://www.rfc-editor.org/rfc/rfc7239.html | 2026-10-21 | No se puede confiar en `Forwarded` |
| 5 | Configure ASP.NET Core to work with proxy servers and load balancers | Microsoft Learn | https://learn.microsoft.com/en-us/aspnet/core/host-and-deploy/proxy-load-balancer | 2026-10-21 | Proxies y redes conocidos; confianza predeterminada solo en loopback; ForwardLimit |
| 6 | Express behind proxies | Express (OpenJS Foundation) | https://expressjs.com/en/guide/behind-proxies.html | 2026-10-21 | `trust proxy` por dirección, subred o número de saltos |
| 7 | RFC 6888, Common Requirements for Carrier-Grade NATs | IETF | https://www.rfc-editor.org/rfc/rfc6888.html | 2026-10-21 | Una dirección IPv4 compartida entre suscriptores |
| 8 | RFC 8981, Temporary Address Extensions for SLAAC in IPv6 | IETF | https://www.rfc-editor.org/rfc/rfc8981.html | 2026-10-21 | Las direcciones IPv6 temporales cambian con el tiempo |
| 9 | How CT works | Proyecto Certificate Transparency | https://certificate.transparency.dev/howctworks/ | 2026-10-21 | Los certificados se registran en bitácoras públicas de solo anexado |
| 10 | Protect your origin server | Cloudflare | https://developers.cloudflare.com/fundamentals/security/protect-your-origin-server/ | 2026-10-21 | Los registros DNS son públicos; protección del origen |
| 11 | App Service access restrictions | Microsoft Learn | https://learn.microsoft.com/en-us/azure/app-service/overview-access-restrictions | 2026-10-21 | Reglas IPv4/IPv6, regla de no coincidencia, sitio scm, excepción de puntos de conexión privados |
| 12 | Control traffic to your AWS resources using security groups | AWS | https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-groups.html | 2026-10-21 | Firewall virtual; sin cargo adicional |
| 13 | Creating and managing an IP set in AWS WAF | AWS | https://docs.aws.amazon.com/waf/latest/developerguide/waf-ip-set-managing.html | 2026-10-21 | CIDR IPv4 e IPv6; versión de IP elegida por conjunto |
| 14 | Using forwarded IP addresses in AWS WAF | AWS | https://docs.aws.amazon.com/waf/latest/developerguide/waf-rule-statement-forwarded-ip-address.html | 2026-10-21 | Los atacantes pueden alterar los encabezados de reenvío |
| 15 | Security policy overview (Cloud Armor) | Google Cloud | https://docs.cloud.google.com/armor/docs/security-policy-overview | 2026-10-21 | Listas de permitidos y denegados IPv4/IPv6; regla predeterminada (página actualizada el 2026-10-14) |
| 16 | IP Access rules | Cloudflare | https://developers.cloudflare.com/waf/tools/ip-access-rules/ | 2026-10-21 | Planes; se recomiendan reglas personalizadas |
| 17 | About Azure VPN Gateway | Microsoft Learn | https://learn.microsoft.com/en-us/azure/vpn-gateway/vpn-gateway-about-vpngateways | 2026-10-21 | Sitio a sitio frente a punto a sitio; SKU; componentes de facturación |
| 18 | VPN Gateway pricing | Microsoft Azure | https://azure.microsoft.com/en-us/pricing/details/vpn-gateway/ | 2026-10-21 | Túneles incluidos, mes de 730 horas, solo estimaciones; las celdas de precio no se mostraron en la consulta (incierto), por lo que las cifras provienen de [19] |
| 19 | Azure Retail Prices REST API, consultada para VPN Gateway | Microsoft | https://learn.microsoft.com/en-us/rest/api/cost-management/retail-prices/azure-retail-prices | 2026-10-21 | Precios por hora al público por región; los precios no USD son solo de referencia |
| 20 | What is AWS Site-to-Site VPN? | AWS | https://docs.aws.amazon.com/vpn/latest/s2svpn/VPC_VPN.html | 2026-10-21 | Dos túneles por conexión; cobro por hora de conexión |
| 21 | AWS VPN pricing | AWS | https://aws.amazon.com/vpn/pricing/ | 2026-10-21 | USD 0.05 por hora, US East (Ohio) |
| 22 | What is AWS Client VPN? | AWS | https://docs.aws.amazon.com/vpn/latest/clientvpn-admin/what-is.html | 2026-10-21 | Acceso remoto desde cualquier ubicación |
| 23 | Cloud VPN overview | Google Cloud | https://docs.cloud.google.com/network-connectivity/docs/vpn/concepts/overview | 2026-10-21 | Solo sitio a sitio; SLA de HA VPN (página actualizada el 2026-10-13) |
| 24 | Cloud VPN pricing | Google Cloud | https://cloud.google.com/vpn/pricing | 2026-10-21 | USD 0.05 por hora de túnel (us-central1); precio de México no leído (incierto) |
| 25 | WireGuard | Proyecto WireGuard | https://www.wireguard.com/ | 2026-10-21 | Componentes de kernel con GPLv2; multiplataforma |
| 26 | strongSwan | Proyecto strongSwan | https://www.strongswan.org/ | 2026-10-21 | Implementación de IPsec/IKE; GPLv2 |
| 27 | Documentación y licencia del repositorio de pfSense | Netgate | https://docs.netgate.com/pfsense/en/latest/general/index.html; https://github.com/pfsense/pfsense/blob/master/LICENSE | 2026-10-21 | Firewall gratuito de código abierto; licencia Apache 2.0 del repositorio; Netgate indica que los componentes incluidos tienen varias licencias |
| 28 | Introducción y licencia del núcleo de OPNsense | Proyecto OPNsense | https://docs.opnsense.org/intro.html; https://github.com/opnsense/core/blob/master/LICENSE | 2026-10-21 | Firewall de código abierto con IPsec y OpenVPN; BSD de 2 cláusulas |
| 29 | IEEE 802.1X-2020, Port-Based Network Access Control | IEEE | https://standards.ieee.org/ieee/802.1X/7345/ | 2026-10-21 | Restringir puertos de la LAN a dispositivos autenticados |
| 30 | What is Tailscale? | Tailscale (secundaria, proveedor) | https://tailscale.com/kb/1151/what-is-tailscale | 2026-10-21 | Ejemplo de red en malla entre redes distintas |
| 31 | Cloudflare One | Cloudflare (secundaria, proveedor) | https://developers.cloudflare.com/cloudflare-one/ | 2026-10-21 | Ejemplo de acceso de confianza cero por identidad y contexto |
| 32 | Connectivity settings, Azure SQL Database | Microsoft Learn | https://learn.microsoft.com/en-us/azure/azure-sql/database/connectivity-settings | 2026-10-21 | Con el acceso de red público deshabilitado solo quedan los puntos de conexión privados |

## Lo que esta nota no decide

Esta nota no elige proveedor, producto de VPN o de firewall, modelo de hospedaje, stack, servidor de base de datos, proveedor de Internet ni topología de producción; todo ello sigue pendiente en P-10. No responde el comportamiento ante la pérdida de conexión (P-10), y la política de red para las funciones no clínicas del doctor la decidió después D-122; no cambia la redacción de RNF-03, RNF-11 ni RN-21, y no afirma que algún control exista o se haya probado.
