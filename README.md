# script-reto_dhcp-dns-apache_Navidad
Se trata de un scapre room ligero con temática navideña para los alumnos de ASIR y SMX

Preparar las Máquinas Virtuales
Crear los 3 servidores con Ubuntu Server 22.04:
- Navidad_DHCP - DHCP Server (192.168.25.10)
- Navidad_DNS - DNS Server (192.168.25.20)
- Navidad_Apache - Web Server (192.168.25.30)

Para empezar basta con ejecutar el script sobre la máquina:
bash 
```
git clone https://github.com/aviladotgibert/script-reto_dhcp-dns-apache_Navidad.git
sudo chmod +x setup_escape_room.sh
sudo bash setup_escape_room.sh
```

<details>
<summary>Haz clic para ver la solución al reto navideño!</summary>

  ````markdown
# 🎄 Escape Room de Redes: Salvando la Navidad 🎅

Laboratorio práctico para administración de sistemas y redes  
(DHCP · DNS · Apache · Linux · Diagnóstico)

---

## 🎄 FASE 1: El DHCP de los Elfos Traviesos

### 📖 Escenario
Los elfos han configurado mal el servidor DHCP.  
Los clientes **no pueden obtener direcciones IP correctamente**.

---

### 📜 Pistas iniciales

En el escritorio del servidor hay un archivo `carta_elfos.txt`:

> 🎅 **Querido administrador:**
>
> Los elfos están hartos de trabajar todo el año.  
> Hemos modificado el servidor DHCP.
>
> Para arreglarlo, necesitarás descubrir:
>
> 1. **¿Qué rango de IPs deben asignarse?**  
>    _Pista:_ «En Navidad, Santa reparte regalos del **50 al 100**»
>
> 2. **¿Cuál es el DNS correcto?**  
>    _Pista:_ «El reno Rodolfo tiene la nariz en el **.20**»
>
> 3. **¿Cuánto tiempo pueden tener los regalos (lease)?**  
>    _Pista:_ «Los regalos duran **24 horas**, pero se reservan **12**»
>
> **Firma:** Los Elfos Rebeldes 🧝

---

### ❌ Configuración incorrecta (ya instalada)

Archivo `/etc/dhcp/dhcpd.conf`:

```bash
# Configuración DHCP incorrecta
subnet 192.168.25.0 netmask 255.255.255.0 {
    range 192.168.25.150 192.168.25.200;  # RANGO INCORRECTO
    option routers 192.168.25.1;
    option domain-name-servers 8.8.8.8;    # DNS INCORRECTO
    option domain-name "poloNorte.local";
    default-lease-time 3600;               # TIEMPO INCORRECTO
    max-lease-time 7200;                   # TIEMPO INCORRECTO
}
````

---

### ✅ Solución esperada

Los alumnos deben:

1. Analizar las pistas
2. Editar `/etc/dhcp/dhcpd.conf`

```bash
subnet 192.168.25.0 netmask 255.255.255.0 {
    range 192.168.25.50 192.168.25.100;
    option routers 192.168.25.1;
    option domain-name-servers 192.168.25.20;
    option domain-name "poloNorte.local";
    default-lease-time 43200;  # 12 horas
    max-lease-time 86400;      # 24 horas
}
```

---

### 🔄 Reiniciar servicio

```bash
sudo systemctl restart isc-dhcp-server
sudo systemctl status isc-dhcp-server
```

---

### 🧪 Pruebas desde cliente

```bash
sudo dhclient -r
sudo dhclient -v
ip addr show
```

---

### 🤖 Sistema de desbloqueo automático

Script `/usr/local/bin/check_dhcp.sh`:

```bash
#!/bin/bash
# Script que verifica si DHCP está bien configurado

CONFIG_FILE="/etc/dhcp/dhcpd.conf"
REWARD_FILE="/var/log/regalo1.txt"
FLAG_FILE="/tmp/dhcp_checked"

if [ -f "$FLAG_FILE" ]; then
    exit 0
fi

if ! systemctl is-active --quiet isc-dhcp-server; then
    exit 1
fi

if grep -q "range 192.168.25.50 192.168.25.100" "$CONFIG_FILE" && \
   grep -q "option domain-name-servers 192.168.25.20" "$CONFIG_FILE" && \
   grep -q "default-lease-time 43200" "$CONFIG_FILE"; then

cat > "$REWARD_FILE" << 'EOF'
🎁 ¡Primer regalo desbloqueado!

Código: RODOLFO-DHCP-OK

Ahora ve al servidor DNS.
Zona: poloNorte.local

Servidor DNS: 192.168.25.20
Usuario SSH: admin
Contraseña: la misma que DHCP
EOF

chmod 644 "$REWARD_FILE"
touch "$FLAG_FILE"
echo "¡DHCP configurado correctamente!" | wall
fi
```

Cron:

```bash
* * * * * /usr/local/bin/check_dhcp.sh
```

---

## 🎄 FASE 2: El DNS de los Renos Confundidos

### 📖 Escenario

Los renos no saben dónde ir porque el DNS está mal configurado.

---

### 🦌 Pistas (`nota_renos.txt`)

* `santa.poloNorte.local` → **192.168.25.30**
* `regalos.poloNorte.local` → **192.168.25.30**
* `taller.poloNorte.local` → **192.168.25.30**

⚠️ **Eliminar registros falsos del Grinch:**

* `grinch.poloNorte.local`
* `carbon.poloNorte.local`

---

### ❌ Zona DNS con errores

Archivo `/etc/bind/db.poloNorte.local`

```dns
santa   IN A 192.168.25.99
regalos IN A 192.168.25.88
taller  IN A 10.0.0.50
grinch  IN A 192.168.25.66
carbon  IN A 192.168.25.13
```

---

### ✅ Solución esperada

```dns
santa   IN A 192.168.25.30
regalos IN A 192.168.25.30
taller  IN A 192.168.25.30
```

Zona inversa y verificación con:

```bash
sudo named-checkconf
sudo named-checkzone poloNorte.local /etc/bind/db.poloNorte.local
sudo systemctl restart bind9
```

---

## 🎄 FASE 3: El Servidor Web de Santa

### 📖 Escenario

Apache está instalado pero **parado y mal configurado**.

---

### ⚙️ Acciones necesarias

```bash
sudo systemctl start apache2
sudo systemctl enable apache2
sudo a2ensite navidad.conf
sudo a2dissite 000-default.conf
sudo systemctl reload apache2
```

Crear estructura web:

```bash
sudo mkdir -p /var/www/navidad/secreto
sudo chown -R www-data:www-data /var/www/navidad
```

---

### 🔐 Autenticación

```bash
sudo htpasswd -c /var/www/navidad/.htpasswd santa
```

Contraseña: `nochebuena`

Archivo `.htaccess`:

```apache
AuthType Basic
AuthName "Área Secreta de Santa"
AuthUserFile /var/www/navidad/.htpasswd
Require valid-user
```

---

## 🎉 Verificación final

* [http://santa.poloNorte.local](http://santa.poloNorte.local)
* [http://santa.poloNorte.local/secreto/](http://santa.poloNorte.local/secreto/)

Credenciales:

```
Usuario: santa
Contraseña: nochebuena
```

🎁 **Código final:** `FELIZ-NAVIDAD-2025`


</details>
