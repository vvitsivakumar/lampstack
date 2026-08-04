#!/bin/bash
#
# Faveo Helpdesk LAMP Stack Development Environment Installer
#
# Configures a LAMP Stack (Linux, Apache, MySQL, PHP)
# development environment for Faveo Helpdesk on Ubuntu 20.04/22.04/24.04.
#
# Copyright (C) 2024 Ladybird Web Solution Pvt Ltd
# Licensed under the GNU General Public License v2 or later.

# --- 1. Color and Banner Setup ---

red=$(tput setaf 1)
green=$(tput setaf 2)
yellow=$(tput setaf 3)
skyblue=$(tput setaf 6)
white=$(tput setaf 7)
reset=$(tput sgr0)

echo -e "$skyblue                                                                                                        $reset"
sleep 0.05
echo -e "$skyblue                        _______ _______ _     _ _______ _______                                         $reset"
sleep 0.05
echo -e "$skyblue                       (_______|_______|_)   (_|_______|_______)                                        $reset"
sleep 0.05
echo -e "$skyblue                         _____  _______ _     _ _____  _     _                                         $reset"
sleep 0.05
echo -e "$skyblue                        |  ___) |  ___  | |   | |  ___) | |   | |                                      $reset"
sleep 0.05
echo -e "$skyblue                        | |     | |   | |\ \ / /| |_____| |___| |                                      $reset"
sleep 0.05
echo -e "$skyblue                        |_|     |_|   |_| \___/ |_______)\_____/                                       $reset"
sleep 0.05
echo -e "$skyblue                                                                                                        $reset"
sleep 0.05
echo -e "$skyblue                        _     _ _______ _       ______ ______  _______  ______ _     _                 $reset"
sleep 0.05
echo -e "$skyblue                       (_)   (_|_______|_)     (_____ (______)(_______)/ _____|_)   | |                $reset"
sleep 0.05
echo -e "$skyblue                        _______ _____  _       _____) )      _ _____  ( (____  _____| |               $reset"
sleep 0.05
echo -e "$skyblue                       |  ___  |  ___) | |     | ____/ |    | |  ___)  \____ \|  _    _)              $reset"
sleep 0.05
echo -e "$skyblue                       | |   | | |_____| |_____| |    | |__/ /| |_____ _____) ) | \ \                 $reset"
sleep 0.05
echo -e "$skyblue                       |_|   |_|_______)_______)_|    |_____/ |_______|______/|_|   \_)               $reset"
sleep 0.05
echo -e "$skyblue                                                                                                        $reset"
sleep 0.05

echo -e "$yellow This script configures LAMP Stack Development Environment on Ubuntu 20.04/22.04/24.04 $reset"
echo -e ""
sleep 0.5

# --- 2. Initial Checks ---

# Must be run with bash, not sh
if readlink /proc/$$/exe | grep -q "dash"; then
    echo -e "$red This installer needs to be run with \"bash\", not \"sh\". $reset"
    exit 1
fi

# Must be run as root
if [[ $EUID -ne 0 ]]; then
    echo -e "$red This script must be run as root user or with sudo privilege $reset"
    exit 1
fi

# OS version check — only allow Ubuntu 20.04, 22.04, or 24.04
OS_VERSION=$(lsb_release -rs 2>/dev/null)
OS_NAME=$(lsb_release -is 2>/dev/null)
if [[ "$OS_NAME" != "Ubuntu" ]] || [[ "$OS_VERSION" != "20.04" && "$OS_VERSION" != "22.04" && "$OS_VERSION" != "24.04" ]]; then
    echo -e "$red This script is only supported on Ubuntu 20.04, 22.04, and 24.04. Detected: $OS_NAME $OS_VERSION $reset"
    exit 1
fi

# Pre-flight: Detect MariaDB and abort early with clear instructions
if dpkg -l | grep -q "^ii.*mariadb"; then
    echo -e "\n$red MariaDB is currently installed on this system. $reset"
    echo -e "$yellow MySQL cannot be installed alongside MariaDB. Please remove it first: $reset"
    echo -e "$skyblue   sudo systemctl stop mariadb $reset"
    echo -e "$skyblue   sudo apt-get purge mariadb-server mariadb-client mariadb-common mariadb-backup galera-4 -y $reset"
    echo -e "$skyblue   sudo apt-get autoremove -y $reset"
    echo -e "$skyblue   sudo rm -rf /var/lib/mysql /etc/mysql $reset"
    echo -e "$skyblue   sudo rm -f /etc/apt/sources.list.d/mariadb*.list $reset"
    echo -e "$skyblue   sudo apt-get update $reset"
    echo -e "$yellow Then re-run this script. $reset\n"
    exit 1
fi

# --- 3. User Input ---

echo -e "\n"
read -r -p "${skyblue}Enter the preferred version for Node.js (Ex: 20.x, 21.x): ${reset}" nodejs_version
echo -e "\n"
read -r -p "${skyblue}Enter the preferred version for PHP (Ex: 8.1, 8.2): ${reset}" php_version
echo -e "\n"
read -r -p "${skyblue}Enter Password for Database ROOT User: ${reset}" db_root_pw
echo -e "\n"
read -r -p "${skyblue}Enter a Domain Name of your choice (e.g., faveo.local): ${reset}" domain_name
echo -e "\n"

# Validate inputs are not empty
if [[ -z "$nodejs_version" || -z "$php_version" || -z "$db_root_pw" || -z "$domain_name" ]]; then
    echo -e "$red All inputs are required. Please re-run the script and fill in all fields. $reset"
    exit 1
fi

# --- 4. System Cleanup and Prerequisites ---

echo -e "$skyblue Removing existing or older versions of LAMP components... $reset"
apt-get purge apache2* mysql-server* mysql-client* php* nodejs* composer* redis-server supervisor -y 2>/dev/null
apt-get autoremove -y 2>/dev/null

echo -e "$skyblue Updating repository cache and installing prerequisites... $reset"
apt-get update

PREREQS="software-properties-common unzip curl zip wget nano snapd gnupg lsb-release apt-transport-https ca-certificates"
if ! apt-get install -y $PREREQS; then
    echo -e "\n$red Prerequisite installation failed. Check your internet connection. $reset\n"
    exit 1
fi

apt-get upgrade -y

# Enable snapd
systemctl enable snapd
systemctl start snapd

# PhpStorm via Snap (optional — won't fail script if it doesn't install)
echo -e "$skyblue Installing PhpStorm via Snap (Optional)... $reset"
snap install phpstorm --classic || echo -e "$yellow Warning: PhpStorm snap installation failed. Continuing. $reset"

# --- 5. Adding Required Repositories ---

echo -e "$skyblue Adding Apache and PHP Repositories... $reset"
add-apt-repository --yes ppa:ondrej/php
add-apt-repository --yes ppa:ondrej/apache2

if [[ $? -ne 0 ]]; then
    echo -e "\n$red Adding Apache and PHP repositories failed. $reset\n"
    exit 1
fi

apt-get update

# --- 6. Installing Node.js ---

echo -e "$skyblue Installing Node.js-$nodejs_version... $reset"
curl -fsSL https://deb.nodesource.com/setup_$nodejs_version | bash -
if ! apt-get install -y nodejs; then
    echo -e "\n$red Node.js-$nodejs_version installation failed. $reset\n"
    exit 1
fi

# --- 7. Installing Apache2 ---

echo -e "$green Installing Apache2... $reset"
if ! apt-get install -y apache2; then
    echo -e "\n$red Apache2 installation failed. $reset\n"
    exit 1
fi
systemctl enable apache2
systemctl start apache2

# --- 8. Installing MySQL 8.4 LTS (Official MySQL APT Repository) ---

echo -e "$green Adding official MySQL 8.4 LTS APT repository... $reset"

OS_CODENAME=$(lsb_release -cs)

curl -fsSL "https://repo.mysql.com/RPM-GPG-KEY-mysql-2025" | gpg --dearmor --yes -o /etc/apt/trusted.gpg.d/mysql.gpg

cat <<EOF > /etc/apt/sources.list.d/mysql.list
deb [arch=amd64 signed-by=/etc/apt/trusted.gpg.d/mysql.gpg] http://repo.mysql.com/apt/ubuntu ${OS_CODENAME} mysql-8.4-lts
deb [arch=amd64 signed-by=/etc/apt/trusted.gpg.d/mysql.gpg] http://repo.mysql.com/apt/ubuntu ${OS_CODENAME} mysql-tools
EOF

if ! apt-get update; then
    echo -e "\n$red Failed to fetch the MySQL 8.4 LTS APT repository. Check the GPG key / repo URL are still valid. $reset\n"
    exit 1
fi

echo -e "$green Installing MySQL 8.4... $reset"
DEBIAN_FRONTEND=noninteractive apt-get install -y mysql-server mysql-client

if [[ $? -ne 0 ]]; then
    echo -e "\n$red MySQL installation failed. $reset\n"
    exit 1
fi

# Verify the installed package actually came from the MySQL 8.4 LTS repo,
# not Ubuntu's own (older) mysql-server — apt silently prefers whichever
# repo is reachable/trusted if the MySQL repo's key or entry is broken.
INSTALLED_MYSQL_VERSION=$(dpkg-query -W -f='${Version}' mysql-server 2>/dev/null)
if [[ "$INSTALLED_MYSQL_VERSION" != 8.4.* ]]; then
    echo -e "\n$red Installed mysql-server is version $INSTALLED_MYSQL_VERSION, not 8.4.x. $reset"
    echo -e "$yellow The MySQL 8.4 LTS repo was not used (likely GPG key/repo issue) and apt fell back to Ubuntu's bundled MySQL. $reset"
    echo -e "$yellow Check: apt-cache policy mysql-server $reset\n"
    exit 1
fi

systemctl enable mysql
# Restart (not just start) to trigger the automated data dictionary upgrade
systemctl restart mysql

# Wait for MySQL socket to be ready
echo -e "$green Waiting for MySQL to be ready... $reset"
for i in {1..15}; do
    if mysqladmin ping --silent 2>/dev/null; then
        break
    fi
    echo "  Waiting... ($i/15)"
    sleep 2
done

if ! mysqladmin ping --silent 2>/dev/null; then
    echo -e "$red MySQL did not start in time. Check: systemctl status mysql $reset"
    exit 1
fi

# Set root password and authentication method
echo -e "$green Configuring MySQL root user... $reset"
mysql -u root <<MYSQL_SCRIPT
ALTER USER 'root'@'localhost' IDENTIFIED WITH caching_sha2_password BY '$db_root_pw';
FLUSH PRIVILEGES;
MYSQL_SCRIPT

if [[ $? -ne 0 ]]; then
    echo -e "\n$red MySQL root user configuration failed. $reset\n"
    exit 1
fi

# --- 9. Installing PHP and Extensions ---

# Upgrade libgd3 first to avoid dependency conflict with php-gd
apt-get install --only-upgrade libgd3 -y 2>/dev/null || true

PHP_PKGS="libapache2-mod-php$php_version php$php_version-mysql php$php_version-cli php$php_version-common php$php_version-fpm php$php_version-soap php$php_version-gd php$php_version-opcache php$php_version-mbstring php$php_version-zip php$php_version-bcmath php$php_version-intl php$php_version-xml php$php_version-curl php$php_version-imap php$php_version-ldap php$php_version-gmp php$php_version-redis php$php_version-memcached"

echo -e "\n$green Installing PHP-$php_version and necessary extensions... $reset"
if ! apt-get install -y php$php_version $PHP_PKGS; then
    echo -e "\n$red PHP-$php_version installation failed. Please ensure version $php_version is supported by ppa:ondrej/php. $reset\n"
    exit 1
fi

# --- 10. Installing wkhtmltopdf ---

echo -e "$green Installing wkhtmltopdf (HTML to PDF)... $reset"

# libssl1.1 is needed by the focal build; add focal-security only if on 22.04
if [[ "$OS_VERSION" == "22.04" ]]; then
    if ! grep -q "focal-security" /etc/apt/sources.list.d/focal-security.list 2>/dev/null; then
        echo "deb http://security.ubuntu.com/ubuntu focal-security main" | tee /etc/apt/sources.list.d/focal-security.list
        apt-get update
    fi
    apt-get install -y libssl1.1 2>/dev/null || true
fi

WKHTMLTOPDF_DEB="wkhtmltox_0.12.6-1.focal_amd64.deb"
WKHTMLTOPDF_URL="https://github.com/wkhtmltopdf/packaging/releases/download/0.12.6-1/$WKHTMLTOPDF_DEB"

wget -q "$WKHTMLTOPDF_URL" -P /tmp/
dpkg -i /tmp/$WKHTMLTOPDF_DEB 2>/dev/null
apt-get --fix-broken install -y
rm -f /tmp/$WKHTMLTOPDF_DEB

if ! command -v wkhtmltopdf &>/dev/null; then
    echo -e "$yellow Warning: wkhtmltopdf installation failed. PDF generation may not work. $reset"
else
    echo -e "$green wkhtmltopdf installed successfully. $reset"
fi

# --- 11. Installing Composer ---

echo -e "$skyblue Installing latest version of Composer... $reset"
EXPECTED_SIGNATURE="$(wget -q -O - https://composer.github.io/installer.sig)"
php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');"
ACTUAL_SIGNATURE="$(php -r "echo hash_file('sha384', 'composer-setup.php');")"

if [ "$EXPECTED_SIGNATURE" != "$ACTUAL_SIGNATURE" ]; then
    echo -e "\n$red Composer hash verification failed. $reset"
    php -r "unlink('composer-setup.php');"
    exit 1
fi

php composer-setup.php --install-dir=/usr/local/bin --filename=composer
if [[ $? -ne 0 ]]; then
    echo -e "\n$red Composer installation failed. $reset\n"
    exit 1
fi
php -r "unlink('composer-setup.php');"

# --- 12. SSL Certificate Generation ---

echo -e "$green Generating Self-Signed SSL Certificates for $domain_name... $reset"
mkdir -p /etc/apache2/ssl

openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/apache2/ssl/private.key \
    -out /etc/apache2/ssl/faveolocal.crt \
    -subj "/C=IN/ST=Karnataka/L=Bangalore/O=Ladybird Web Solutions Pvt Ltd/OU=Development Team/CN=$domain_name" 2>/dev/null

if [[ $? -ne 0 ]]; then
    echo -e "$red SSL certificate generation failed. $reset"
    exit 1
fi

# Self-signed cert acts as its own CA — no separate chain needed, just copy for VirtualHost compatibility
cp /etc/apache2/ssl/faveolocal.crt /etc/apache2/ssl/faveorootCA.crt

# Add host entry only if not already present
if ! grep -q "$domain_name" /etc/hosts; then
    echo "127.0.0.1 $domain_name" >> /etc/hosts
fi

cp /etc/apache2/ssl/faveorootCA.crt /usr/local/share/ca-certificates/faveorootCA.crt
update-ca-certificates 2>/dev/null

echo -e "$green SSL certificates generated successfully. Remember to trust this certificate in your browser. $reset"

# --- 13. Installing Redis and Supervisor ---

echo -e "$green Installing Redis and Supervisor... $reset"
apt-get install -y redis-server supervisor
systemctl enable redis-server
systemctl start redis-server
systemctl enable supervisor
systemctl start supervisor

# Supervisor config files
FAVEO_SUPERVISOR_CONF="/etc/supervisor/conf.d/faveo-worker.conf"
FAVEO_SUPERVISOR_EXAMPLE="/home/supervisor-example-conf-file"
touch "$FAVEO_SUPERVISOR_CONF"

cat <<EOF > "$FAVEO_SUPERVISOR_EXAMPLE"
[program:faveo-Horizon]
process_name=%(program_name)s
command=php /var/www/faveo/artisan horizon
autostart=true
autorestart=true
user=www-data
redirect_stderr=true
stdout_logfile=/var/www/faveo/storage/logs/horizon-worker.log

[program:faveo-websockets]
process_name=%(program_name)s
command=php /var/www/faveo/artisan websockets:serve
autostart=true
autorestart=true
user=root
redirect_stderr=true
stdout_logfile=/var/www/faveo/storage/logs/websocket-worker.log

# NOTE: Update /var/www/faveo paths to your actual Faveo installation root,
#       then copy this file content into: $FAVEO_SUPERVISOR_CONF
EOF

# --- 14. Installing phpMyAdmin ---

echo -e "$green Installing phpMyAdmin... $reset"
PHPMYADMIN_VERSION="5.2.2"
PHPMYADMIN_ZIP="phpMyAdmin-${PHPMYADMIN_VERSION}-all-languages.zip"
PHPMYADMIN_DIR="phpMyAdmin-${PHPMYADMIN_VERSION}-all-languages"
INSTALL_PATH="/usr/share"

wget -q "https://files.phpmyadmin.net/phpMyAdmin/${PHPMYADMIN_VERSION}/${PHPMYADMIN_ZIP}" -P /tmp/
unzip -q /tmp/$PHPMYADMIN_ZIP -d $INSTALL_PATH

# Remove old install if re-running
rm -rf $INSTALL_PATH/phpmyadmin
mv $INSTALL_PATH/$PHPMYADMIN_DIR $INSTALL_PATH/phpmyadmin
rm -f /tmp/$PHPMYADMIN_ZIP

mkdir -p $INSTALL_PATH/phpmyadmin/tmp
chown -R www-data:www-data $INSTALL_PATH/phpmyadmin
chmod 750 $INSTALL_PATH/phpmyadmin/tmp   # FIX: was 777, use 750 instead

# phpMyAdmin Apache config
cat <<EOF > /etc/apache2/conf-available/phpmyadmin.conf
Alias /phpmyadmin $INSTALL_PATH/phpmyadmin
Alias /phpMyAdmin $INSTALL_PATH/phpmyadmin

<Directory $INSTALL_PATH/phpmyadmin/>
    AddDefaultCharset UTF-8
    <IfModule mod_authz_core.c>
        <RequireAny>
            Require all granted
        </RequireAny>
    </IfModule>
</Directory>
EOF

# --- 15. Apache VirtualHost and PHP Configuration ---

echo -e "$green Configuring Apache VirtualHost... $reset"

# Welcome page — credentials are NOT embedded for security
cat <<EOF > /var/www/html/index.html
<!doctype html>
<html lang="en">
<head>
    <title>Faveo Welcome Page</title>
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <link rel="stylesheet" href="https://use.fontawesome.com/releases/v5.7.0/css/all.css">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.2.0/dist/css/bootstrap.min.css" rel="stylesheet">
    <style>
        h3 { text-align: center; margin-top: 0%; font-size: 55px; color: steelblue; text-shadow: 3px 3px lightblue; font-family: Serif; }
        h4 { margin-bottom: 10px; font-size: 20px; color: green; text-shadow: 2px 2px lightblue; margin-right: 300px; font-family: Serif; }
        .cod { text-align: center; margin-top: 10%; font-size: 19px; color: black; font-family: Serif; }
    </style>
</head>
<body>
<div class="container content">
    <img src="https://upload.wikimedia.org/wikipedia/commons/b/b1/Faveo_Logo.png" class="img-thumbnail float-right" alt="faveo logo" style="width:100px;height:50px;">
    <h3>Welcome to Faveo Helpdesk Development Environment</h3>
    <div class="row">
        <div class="col-sm-6">
            <img src="https://assets.hongkiat.com/uploads/mean-vs-lamp-stacks/01-lamp-stack-tech-clouds.jpg?v2" class="rounded-circle float-right" alt="lamp" style="margin-right:20px;width:500px;height:500px;">
        </div>
        <div class="col-sm-6">
            <h4>Domain Name: https://$domain_name</h4><br>
            <h4>phpMyAdmin URL: https://$domain_name/phpmyadmin</h4><br>
            <h4>Database Username: root</h4><br>
            <h4>Web Server Root: /var/www/html</h4><br>
            <h4>Supervisor Config: $FAVEO_SUPERVISOR_CONF</h4><br>
            <h4>Supervisor Example: $FAVEO_SUPERVISOR_EXAMPLE</h4><br>
            <h4>See /var/www/credentials.txt for login details (keep this file secure).</h4><br>
            <h5 class="cod"><i>Contact DevOps Team to configure the PhpStorm IDE license.</i></h5>
            <h5 class="cod"><i>Contact your Team Leader for further assistance. Happy Coding!</i></h5>
        </div>
    </div>
</div>
</body>
</html>
EOF

# Apache SSL VirtualHost
cat <<EOF > /etc/apache2/sites-available/faveo-ssl.conf
<VirtualHost *:80>
    ServerName $domain_name
    DocumentRoot /var/www/html
    <Directory /var/www/html>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>
    ErrorLog /var/log/apache2/faveo-error.log
    CustomLog /var/log/apache2/faveo-access.log combined
    RewriteEngine on
    RewriteCond %{SERVER_NAME} =$domain_name
    RewriteRule ^ https://%{SERVER_NAME}%{REQUEST_URI} [END,NE,R=permanent]
</VirtualHost>

<IfModule mod_ssl.c>
<VirtualHost *:443>
    ServerName $domain_name
    DocumentRoot /var/www/html
    <Directory /var/www/html>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>
    ErrorLog /var/log/apache2/faveo-error.log
    CustomLog /var/log/apache2/faveo-access.log combined
    SSLEngine on
    SSLCertificateFile /etc/apache2/ssl/faveolocal.crt
    SSLCertificateKeyFile /etc/apache2/ssl/private.key
    # SSLCertificateChainFile is intentionally omitted for self-signed certs
</VirtualHost>
</IfModule>
EOF

# PHP INI settings
echo -e "$green Applying PHP settings... $reset"

PHP_SETTINGS=(
    "file_uploads = On"
    "allow_url_fopen = On"
    "short_open_tag = On"
    "memory_limit = -1"
    "cgi.fix_pathinfo = 0"
    "upload_max_filesize = 100M"
    "post_max_size = 100M"
    "max_execution_time = 360"
)

PHP_INIs=(
    "/etc/php/$php_version/apache2/php.ini"
    "/etc/php/$php_version/fpm/php.ini"
    "/etc/php/$php_version/cli/php.ini"
)

for INI_FILE in "${PHP_INIs[@]}"; do
    if [[ ! -f "$INI_FILE" ]]; then
        echo -e "$yellow Warning: PHP config file not found: $INI_FILE — skipping. $reset"
        continue
    fi
    for SETTING in "${PHP_SETTINGS[@]}"; do
        KEY=$(echo "$SETTING" | awk -F' = ' '{print $1}' | xargs)
        # Replace active or commented-out line; append if absent
        if grep -qE "^${KEY}\s*=" "$INI_FILE"; then
            sed -i "s|^${KEY}\s*=.*|$SETTING|g" "$INI_FILE"
        elif grep -qE "^;\s*${KEY}\s*=" "$INI_FILE"; then
            sed -i "s|^;\s*${KEY}\s*=.*|$SETTING|g" "$INI_FILE"
        else
            echo "$SETTING" >> "$INI_FILE"
        fi
    done
done

# Enable required Apache modules and sites
a2enmod rewrite ssl proxy_fcgi setenvif

a2dissite 000-default.conf
a2ensite faveo-ssl.conf

# Enable PHP-FPM conf only if the file exists
if [[ -f "/etc/apache2/conf-available/php${php_version}-fpm.conf" ]]; then
    a2enconf php${php_version}-fpm
else
    echo -e "$yellow Warning: php${php_version}-fpm Apache conf not found. Skipping. $reset"
fi

a2enconf phpmyadmin

# Restart services
systemctl restart php${php_version}-fpm
systemctl restart apache2

# --- 16. Save Credentials Securely ---

# FIX: credentials.txt stored outside web root, owned by root, not www-data
CREDENTIALS_FILE="/root/faveo-credentials.txt"
cat <<EOF > "$CREDENTIALS_FILE"
Faveo Development Environment Credentials
==========================================
URL:                https://$domain_name
phpMyAdmin URL:     https://$domain_name/phpmyadmin
Database Username:  root
Database Password:  $db_root_pw
Web Root:           /var/www/html
Supervisor Config:  $FAVEO_SUPERVISOR_CONF
Supervisor Example: $FAVEO_SUPERVISOR_EXAMPLE
==========================================
Keep this file secure. Do not share it.
EOF
chmod 600 "$CREDENTIALS_FILE"

# --- 17. Final Output ---

echo -e "\n"
echo -e "$yellow ######################################################################### $reset"
echo -e "\n"
echo -e "$green Faveo Development Environment installed successfully! $reset"
echo -e "$green Credentials saved to: $reset $skyblue $CREDENTIALS_FILE $reset $yellow (root only, chmod 600) $reset"
echo -e "$green Visit: $reset $skyblue https://$domain_name $reset"
echo -e "\n"
echo -e "$green Credentials Summary: $reset"
echo -e "  * $green phpMyAdmin URL:         $reset $skyblue https://$domain_name/phpmyadmin $reset"
echo -e "  * $green MySQL Username:         $reset $skyblue root $reset"
echo -e "  * $green MySQL Root Password:    $reset $skyblue $db_root_pw $reset"
echo -e "  * $green Web Root Directory:     $reset $skyblue /var/www/html $reset"
echo -e "  * $green PHP Version:            $reset $skyblue $php_version $reset"
echo -e "  * $green Node.js Version:        $reset $skyblue $nodejs_version $reset"
echo -e "\n"
echo -e "$yellow ######################################################################### $reset"

exit 0
