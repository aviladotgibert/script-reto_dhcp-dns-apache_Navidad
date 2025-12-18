#!/bin/bash
# Script de configuración automática para el Escape Room
# Ejecutar como root

echo "¿Qué servidor estás configurando? (dhcp/dns/web)"
read SERVER_TYPE

# Crear usuario para los alumnos
useradd -m -s /bin/bash admin
echo "admin:NavidadSanta2024" | chpasswd
usermod -aG sudo admin

# Configurar SSH
sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config
systemctl restart sshd

case $SERVER_TYPE in
    dhcp)
        # Instalar DHCP Server
        apt update
        apt install -y isc-dhcp-server
        
        # Configurar interfaz
        echo 'INTERFACESv4="ens33"' > /etc/default/isc-dhcp-server
        
        # Crear configuración incorrecta
        cat > /etc/dhcp/dhcpd.conf << 'EOF'
# Configuración DHCP incorrecta
subnet 192.168.25.0 netmask 255.255.255.0 {
    range 192.168.25.150 192.168.25.200;
    option routers 192.168.25.1;
    option domain-name-servers 8.8.8.8;
    option domain-name "poloNorte.local";
    default-lease-time 3600;
    max-lease-time 7200;
}
EOF
        
        # Crear carta de los elfos
        cat > /home/admin/carta_elfos.txt << 'EOF'
🎅 Querido administrador:

Los elfos están hartos de trabajar todo el año. Hemos modificado el servidor DHCP.
Para arreglarlo, necesitarás descubrir:

1. ¿Qué rango de IPs deben asignarse? 
   Pista: "En Navidad, Santa reparte regalos del 50 al 100"
   
2. ¿Cuál es el DNS correcto?
   Pista: "El reno Rodolfo tiene la nariz en el .20"
   
3. ¿Cuánto tiempo pueden tener los regalos (lease)?
   Pista: "Los regalos duran 24 horas, pero se reservan 12"

Firma: Los Elfos Rebeldes 🧝

IMPORTANTE: Usa los comandos que conoces:
- sudo systemctl status isc-dhcp-server
- sudo systemctl restart isc-dhcp-server
- sudo nano /etc/dhcp/dhcpd.conf
EOF
        chown admin:admin /home/admin/carta_elfos.txt
        
        # Crear script de verificación
        cat > /usr/local/bin/check_dhcp.sh << 'EOF'
#!/bin/bash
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
    
    cat > "$REWARD_FILE" << 'EEOF'
🎁 ¡Primer regalo desbloqueado!

Código: RODOLFO-DHCP-OK

Ahora ve al servidor DNS:
- Servidor: 192.168.25.20
- Usuario: admin
- Contraseña: NavidadSanta2024
- Zona a configurar: poloNorte.local

¡Los renos te esperan! 🦌
EEOF
    
    chmod 644 "$REWARD_FILE"
    touch "$FLAG_FILE"
    
    # Notificar
    echo "¡¡¡ENHORABUENA!!! DHCP OK - Lee /var/log/regalo1.txt" | wall
fi
EOF
        chmod +x /usr/local/bin/check_dhcp.sh
        
        # Añadir cron
        echo "* * * * * /usr/local/bin/check_dhcp.sh" | crontab -
        
        # NO iniciar el servicio (los alumnos deben hacerlo)
        systemctl stop isc-dhcp-server
        systemctl disable isc-dhcp-server
        
        echo " Servidor DHCP configurado"
        ;;
        
    dns)
        # Instalar BIND9
        apt update
        apt install -y bind9 bind9utils bind9-doc
        
        # Crear nota de los renos
        cat > /home/admin/nota_renos.txt << 'EOF'
🦌 Los Renos te Ayudan:

- Rodolfo dice que Santa vive en "santa.poloNorte.local" (IP: .30)
- Dasher dice que los regalos están en "regalos.poloNorte.local" (IP: .30)
- Blitzen dice que el taller está en "taller.poloNorte.local" (IP: .30)

⚠️ CUIDADO: El Grinch ha añadido registros falsos:
- "grinch.poloNorte.local"
- "carbon.poloNorte.local"

¡Elimínalos de /etc/bind/db.poloNorte.local!

Comandos útiles:
- sudo systemctl status bind9
- sudo named-checkconf
- sudo named-checkzone poloNorte.local /etc/bind/db.poloNorte.local
- nslookup santa.poloNorte.local 192.168.25.20
EOF
        chown admin:admin /home/admin/nota_renos.txt
        
        # Configurar zona
        cat > /etc/bind/named.conf.local << 'EOF'
zone "poloNorte.local" {
    type master;
    file "/etc/bind/db.poloNorte.local";
};
EOF
        
        # Crear zona con errores
        cat > /etc/bind/db.poloNorte.local << 'EOF'
$TTL    604800
@       IN      SOA     ns.poloNorte.local. admin.poloNorte.local. (
                              2
                         604800
                          86400
                        2419200
                         604800 )
;
@       IN      NS      ns.poloNorte.local.
ns      IN      A       192.168.25.20

; Registros incorrectos
santa       IN      A       192.168.25.99
regalos     IN      A       192.168.25.88
taller      IN      A       10.0.0.50

; Registros del Grinch (ELIMINAR)
grinch      IN      A       192.168.25.66
carbon      IN      A       192.168.25.13
EOF
        
        # Script de verificación
        cat > /usr/local/bin/check_dns.sh << 'EOF'
#!/bin/bash
ZONE_FILE="/etc/bind/db.poloNorte.local"
REVERSE_ZONE="/etc/bind/db.192.168.25"
REWARD_FILE="/var/www/html/pista2.html"
FLAG_FILE="/tmp/dns_checked"

if [ -f "$FLAG_FILE" ]; then
    exit 0
fi

if ! systemctl is-active --quiet bind9; then
    exit 1
fi

if grep -q "santa.*IN.*A.*192.168.25.30" "$ZONE_FILE" && \
   grep -q "regalos.*IN.*A.*192.168.25.30" "$ZONE_FILE" && \
   grep -q "taller.*IN.*A.*192.168.25.30" "$ZONE_FILE" && \
   ! grep -q "grinch" "$ZONE_FILE" && \
   ! grep -q "carbon" "$ZONE_FILE" && \
   [ -f "$REVERSE_ZONE" ]; then
    
    mkdir -p /var/www/html
    cat > "$REWARD_FILE" << 'EEOF'
<!DOCTYPE html>
<html>
<head><meta charset="UTF-8"><title>🎁 Regalo 2</title></head>
<body style="background:#0f4d0f;color:white;font-family:Arial;padding:50px;text-align:center;">
<h1>🎁 ¡Segundo Regalo Desbloqueado!</h1>
<h2>Código: RENOS-DNS-OK</h2>
<p>Ahora ve a: <strong>http://santa.poloNorte.local</strong></p>
<p>Pero... ¡el servidor web no funciona!</p>
<hr>
<p>Servidor Web: <strong>192.168.25.30</strong></p>
<p>Usuario: admin</p>
<p>Contraseña: NavidadSanta2024</p>
</body>
</html>
EEOF
    
    chmod 644 "$REWARD_FILE"
    touch "$FLAG_FILE"
    
    echo "¡¡¡DNS OK!!! Accede a http://192.168.25.20/pista2.html desde un navegador" | wall
fi
EOF
        chmod +x /usr/local/bin/check_dns.sh
        
        echo "* * * * * /usr/local/bin/check_dns.sh" | crontab -
        
        # Instalar apache ligero para servir la pista
        apt install -y apache2
        systemctl enable apache2
        
        echo " Servidor DNS configurado"
        ;;
        
    web)
        # Instalar Apache
        apt update
        apt install -y apache2 apache2-utils
        
        # Crear instrucciones
        cat > /home/admin/instrucciones_apache.txt << 'EOF'
🎅 Instrucciones de Santa:

1. El servidor Apache NO está iniciado (arrancadlo)
2. Hay un VirtualHost en /etc/apache2/sites-available/navidad.conf
3. Está DESHABILITADO (hay que habilitarlo)
4. La página debe estar en /var/www/navidad/
5. Necesitáis crear los directorios y archivos

Comandos clave:
- sudo systemctl start apache2
- sudo a2ensite navidad.conf
- sudo a2dissite 000-default.conf
- sudo systemctl reload apache2

Pista: El ServerName es "santa.poloNorte.local"
EOF
        chown admin:admin /home/admin/instrucciones_apache.txt
        
        # Crear VirtualHost
        cat > /etc/apache2/sites-available/navidad.conf << 'EOF'
<VirtualHost *:80>
    ServerName santa.poloNorte.local
    ServerAlias regalos.poloNorte.local taller.poloNorte.local
    
    DocumentRoot /var/www/navidad
    
    <Directory /var/www/navidad>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>
    
    ErrorLog ${APACHE_LOG_DIR}/navidad_error.log
    CustomLog ${APACHE_LOG_DIR}/navidad_access.log combined
</VirtualHost>
EOF
        
        # NO habilitar el sitio (lo harán los alumnos)
        # NO crear /var/www/navidad (lo harán los alumnos)
        
        # Parar Apache
        systemctl stop apache2
        systemctl disable apache2
        
        echo " Servidor Web configurado"
        ;;
        
    *)
        echo " Tipo de servidor no válido"
        exit 1
        ;;
esac

echo ""
echo "=========================================="
echo "Configuración completada para: $SERVER_TYPE"
echo "Usuario: admin"
echo "Contraseña: NavidadSanta2024"
echo "=========================================="
