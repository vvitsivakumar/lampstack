#!/bin/bash
#
#  Faveo Helpdesk LAMP Stack Development Environment
#
#  Copyright (C) 2020 Ladybird Web Solution Pvt Ltd
#
#  Author Mohammad Asif, Thirumoorthi Duraipandi & Viswash S
#  Email  vishwas.s@ladybirdweb.com thirumoorthi.duraipandi@gmail.com er.m.asif@gmail.com
#
#  This program is free software; you can redistribute it and/or modify
#  it under the terms of the GNU General Public License as published by
#  the Free Software Foundation; either version 2 of the License, or
#  (at your option) any later version.
#
#  This program is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#  GNU General Public License for more details.
#
#  You should have received a copy of the GNU General Public License
#  along with this program; if not, see <http://www.gnu.org/licenses>.


# Colour variables for the script.
red=`tput setaf 1`

green=`tput setaf 2`

yellow=`tput setaf 11`

skyblue=`tput setaf 14`

white=`tput setaf 15`

reset=`tput sgr0`

# Helper functions for consistent, readable step-by-step output.

step_start() {
	echo -e "\n$skyblue ==> $1... $reset"
}

step_done() {
	echo -e "$green ==> $1 Completed. $reset"
	sleep 1.5
}

step_fail() {
	echo -e "\n$red ==> $1 Failed. Check your Internet connection or contact the Server Team. $reset\n"
}

# Faveo Banner.

echo -e "$skyblue                                                                                                                         $reset"
sleep 0.05
echo -e "$skyblue                                        _______ _______ _     _ _______ _______                                          $reset"
sleep 0.05
echo -e "$skyblue                                       (_______|_______|_)   (_|_______|_______)                                         $reset"
sleep 0.05
echo -e "$skyblue                                        _____   _______ _     _ _____   _     _                                          $reset"
sleep 0.05
echo -e "$skyblue                                       |  ___) |  ___  | |   | |  ___) | |   | |                                         $reset"
sleep 0.05
echo -e "$skyblue                                       | |     | |   | |\ \ / /| |_____| |___| |                                         $reset"
sleep 0.05
echo -e "$skyblue                                       |_|     |_|   |_| \___/ |_______)\_____/                                          $reset"
sleep 0.05
echo -e "$skyblue                                                                                                                         $reset"
sleep 0.05
echo -e "$skyblue                              _     _ _______ _       ______ ______  _______  ______ _     _                            $reset"
sleep 0.05
echo -e "$skyblue                             (_)   (_|_______|_)     (_____ (______)(_______)/ _____|_)   | |                            $reset"
sleep 0.05
echo -e "$skyblue                              _______ _____   _       _____) )     _ _____  ( (____  _____| |                            $reset"
sleep 0.05
echo -e "$skyblue                             |  ___  |  ___) | |     |  ____/ |   | |  ___)  \____ \|  _   _)                            $reset"
sleep 0.05
echo -e "$skyblue                             | |   | | |_____| |_____| |    | |__/ /| |_____ _____) ) |  \ \                             $reset"
sleep 0.05
echo -e "$skyblue                             |_|   |_|_______)_______)_|    |_____/ |_______|______/|_|   \_)                            $reset"
sleep 0.05
echo -e "$skyblue                                                                                                                         $reset"
sleep 0.05
echo -e "$skyblue                                                                                                                         $reset"
sleep 0.05

echo -e "$yellow               This script configures LAMP Stack Development Environment on Ubuntu 20.04, 22.04, 24.04 and newer Distro's $reset"
echo -e "                                                                                                          "
sleep 0.5

if readlink /proc/$$/exe | grep -q "dash"; then
	echo -e "$red This installer needs to be run with \"bash\", not \"sh\". $reset"
	exit 1
fi

# Checking for the Super User.

if [[ $EUID -ne 0 ]]; then
	echo -e "$red This script must be run as root user or with sudo privilege. $reset"
	exit 1
fi

# Drop any sury.org php/apache2 source left over from an earlier run (or
# preinstalled on the image): apt refuses to read the source list at all,
# breaking every apt-get call below, if two entries for the same repo
# reference different keyring paths. Also drop the ondrej Launchpad PPA
# entries an older version of this script used to add via
# add-apt-repository: they're superseded by sury.org below, and a PPA
# entry that 404s on this release (no build published yet) makes every
# subsequent apt-get update in this script report failure even once the
# repos actually needed have been added successfully.
grep -rlE 'packages\.sury\.org/(php|apache2)|ppa\.launchpadcontent\.net/ondrej/(php|apache2)' /etc/apt/sources.list.d/ 2>/dev/null | xargs -r rm -f

# Uninstalling existing or Older versions

step_start "Cleaning older or existing package versions"

apt-get purge php8.4* php8.3* php8.2* php8.1* php7.3* php7.4* mariadb* mysql-server* mysql-client* mysql-common* mysql-apt-config* nodejs* composer* apache2* redis-server supervisor -y

# Remove any MySQL apt source/keyring left behind by a previous run (e.g. one
# that failed after adding the repo but before finishing) - a stale entry
# here breaks every later apt-get update, not just the MySQL install step.
rm -f /etc/apt/sources.list.d/mysql.list /usr/share/keyrings/mysql-archive-keyring.gpg

step_done "Cleaning older packages"

# Updating Repository cache and Installing prerequisites

step_start "Updating repository cache and installing prerequisites"

apt-get update; apt-get install software-properties-common unzip curl zip wget nano snapd gnupg -y ; apt-get upgrade -y

if [[ $? != 0 ]]; then
	step_fail "Prerequisite installation"
	exit 1
fi

step_done "Prerequisite installation"

step_start "Enabling and starting the snapd service"

systemctl enable snapd
systemctl start snapd

step_done "Snapd service setup"

# Installing Network Utility Tools

step_start "Installing network utility tools (nmap, arp-scan, nbtscan, avahi-utils, net-tools)"

apt-get install -y nmap arp-scan nbtscan avahi-utils net-tools

if [[ $? != 0 ]]; then
	step_fail "Network utility tools installation"
else
	step_done "Network utility tools installation"
fi

# PhpStorm IDE is optional.

echo -e "\n"
read -p "$skyblue Do you want to install PhpStorm IDE? (y/n): $reset" install_phpstorm
echo -e "\n"

if [[ $install_phpstorm =~ ^[Yy]$ ]]; then
	step_start "Installing PhpStorm IDE"

	snap install phpstorm --classic

	if [[ $? != 0 ]]; then
		step_fail "PhpStorm installation"
	else
		step_done "PhpStorm installation"
	fi
else
	echo -e "$yellow Skipping PhpStorm installation. $reset"
fi

# Adding Required Repositories.

step_start "Adding required PHP and Apache2 repositories"

# packages.sury.org is ondrej's canonical source and tracks new Ubuntu
# releases faster than the Launchpad PPA mirrors (ppa:ondrej/php,
# ppa:ondrej/apache2), which 404 on releases the mirror hasn't built yet.
curl -sSL https://packages.sury.org/php/README.txt | bash -x
curl -sSL https://packages.sury.org/apache2/README.txt | bash -x
apt-get update

if [[ $? != 0 ]]; then
	step_fail "Adding Apache and PHP repositories"
	exit 1
fi

step_done "Adding required repositories"

# Collecting configuration details from the user.

echo -e "\n$yellow ######################################################################### $reset"
echo -e "$yellow  Please provide the following configuration details: $reset"
echo -e "$yellow ######################################################################### $reset\n"

read -p "$skyblue Enter the prefered version for Nodejs (Ex: 18.x,20.x,22.x etc..): $reset" nodejs_version
read -p "$skyblue Enter the prefered version for PHP (Ex: 8.2,8.4): $reset" php_version
echo -e "$skyblue Choose the Database Server to install: $reset"
echo -e "$skyblue   1) MySQL $reset"
echo -e "$skyblue   2) MariaDB $reset"
read -p "$skyblue Enter your choice (1 or 2 - leave blank for default 2/MariaDB): $reset" db_choice
db_choice=${db_choice:-2}

if [[ $db_choice == 1 ]]; then
	db_choice=mysql
elif [[ $db_choice == 2 ]]; then
	db_choice=mariadb
else
	echo -e "\n$red Invalid choice: $db_choice. Please enter 1 for MySQL or 2 for MariaDB. $reset\n"
	exit 1
fi

if [[ $db_choice == mysql ]]; then
	read -p "$skyblue Enter the prefered version for MySQL (Ex: 8.0,8.4 - leave blank for default 8.4): $reset" mysql_version
	# MySQL 8.4 is the current LTS release, so it is the sensible default
	# over the earlier 8.0 series.
	mysql_version=${mysql_version:-8.4}
else
	read -p "$skyblue Enter the prefered version for MariaDB (Ex: 10.6,10.11,11.4,11.8 - leave blank for default 10.11): $reset" mariadb_version
	# Not every MariaDB series has packages for every Ubuntu release (e.g. 10.6
	# has no build for newer codenames) - default to 10.11, which currently
	# covers 20.04, 22.04, 24.04 and newer, rather than hardcoding one series.
	mariadb_version=${mariadb_version:-10.11}
fi

read -p "$skyblue Enter Password for Database ROOT User: $reset" db_root_pw
read -p "$skyblue Enter a Domain Name of your choice to generate Self Signed Certificates: $reset" domain_name

echo -e "\n"

if [[ $db_choice == mysql ]]; then
	# The MySQL APT repository serves every supported series from one URL;
	# which series you get is picked via the "component" name, not the host/path.
	case "$mysql_version" in
		8.0) mysql_repo_component="mysql-8.0" ;;
		8.4) mysql_repo_component="mysql-8.4-lts" ;;
		*)
			echo -e "\n$red Unsupported MySQL version: $mysql_version. Supported versions are 8.0, 8.4. $reset\n"
			exit 1
			;;
	esac

	step_start "Configuring MySQL-$mysql_version repository"

	curl -fsSL https://repo.mysql.com/RPM-GPG-KEY-mysql-2025 | gpg --dearmor -o /usr/share/keyrings/mysql-archive-keyring.gpg

	if [[ $? != 0 ]]; then
		step_fail "Downloading MySQL APT repository signing key"
		exit 1
	fi

	echo "deb [signed-by=/usr/share/keyrings/mysql-archive-keyring.gpg] https://repo.mysql.com/apt/ubuntu/ $(lsb_release -cs) $mysql_repo_component" > /etc/apt/sources.list.d/mysql.list

	apt-get update

	if [[ $? != 0 ]]; then
		step_fail "MySQL-$mysql_version repository cache refresh"
		exit 1
	fi

	step_done "MySQL-$mysql_version repository configuration"
else
	step_start "Downloading MariaDB repository setup script"

	curl -LsS -O https://downloads.mariadb.com/MariaDB/mariadb_repo_setup

	if [[ $? != 0 ]]; then
		step_fail "Downloading MariaDB repository setup script"
		exit 1
	fi

	step_done "MariaDB repository setup script download"

	step_start "Configuring MariaDB-$mariadb_version repository"

	bash mariadb_repo_setup --mariadb-server-version=$mariadb_version

	if [[ $? != 0 ]]; then
		step_fail "Adding MariaDB-$mariadb_version repository"
		exit 1
	fi

	rm -f mariadb_repo_setup

	# The MariaDB repo only ever carries one series at a time, so its packages
	# are named plainly (mariadb-server/mariadb-client) with no version suffix -
	# refresh the cache now so that series is visible to the later install step.
	apt-get update

	if [[ $? != 0 ]]; then
		step_fail "MariaDB-$mariadb_version repository cache refresh"
		exit 1
	fi

	step_done "MariaDB-$mariadb_version repository configuration"
fi

# Configuring and Installing Prefered version of Nodejs Repository

# Normalize input so both "22" and "22.x" resolve to the NodeSource "22.x" slug.
nodejs_version="${nodejs_version%.x}.x"

step_start "Installing Node.js-$nodejs_version"

curl -fsSL https://deb.nodesource.com/setup_$nodejs_version -o /tmp/nodesource_setup.sh

if [[ $? != 0 ]]; then
	step_fail "Downloading Node.js-$nodejs_version setup script"
	exit 1
fi

bash /tmp/nodesource_setup.sh

if [[ $? != 0 ]]; then
	step_fail "Node.js-$nodejs_version repository setup"
	exit 1
fi

rm -f /tmp/nodesource_setup.sh

apt update ; apt install nodejs -y

if [[ $? != 0 ]]; then
	step_fail "Node.js-$nodejs_version installation"
	exit 1
fi

step_done "Node.js-$nodejs_version installation"

# Installing Apache2

step_start "Installing Apache2"

apt install apache2 -y

if [[ $? != 0 ]]; then
	step_fail "Apache2 installation"
	exit 1
fi

systemctl enable apache2
systemctl start apache2

step_done "Apache2 installation"

# Installing the chosen Database Server

if [[ $db_choice == mysql ]]; then
	step_start "Installing MySQL-$mysql_version"

	# Unlike MariaDB, the MySQL apt package prompts (via debconf) for the root
	# password during install instead of leaving root on auth_socket - preseed
	# it with the password already collected above so it isn't asked twice
	# and so root ends up with the password the rest of this script expects.
	debconf-set-selections <<< "mysql-community-server mysql-community-server/root-password password $db_root_pw"
	debconf-set-selections <<< "mysql-community-server mysql-community-server/re-root-password password $db_root_pw"

	DEBIAN_FRONTEND=noninteractive apt install -y mysql-client mysql-server

	if [[ $? != 0 ]]; then
		step_fail "MySQL-$mysql_version installation"
		exit 1
	fi

	systemctl enable mysql
	systemctl start mysql

	step_done "MySQL-$mysql_version installation"
else
	step_start "Installing MariaDB-$mariadb_version"

	apt install mariadb-client mariadb-server -y

	if [[ $? != 0 ]]; then
		step_fail "MariaDB-$mariadb_version installation"
		exit 1
	fi

	systemctl enable mariadb
	systemctl start mariadb

	step_done "MariaDB-$mariadb_version installation"
fi

# Updating Database root user password
#
# MySQL already has this password set via the debconf preseed used at install
# time above, so only MariaDB (which defaults root to auth_socket, no
# password) needs the password applied here.

if [[ $db_choice != mysql ]]; then
	step_start "Configuring Database root user password"

	mysql -e "alter user root@localhost identified by '$db_root_pw'"

	if [[ $? != 0 ]]; then
		step_fail "Database root password configuration"
		exit 1
	fi

	step_done "Database root password configuration"
fi

# Installing prefered version of PHP

step_start "Installing PHP-$php_version and required extensions"

if [[ $php_version == 8.1 || $php_version == 8.2 || $php_version == 8.3 || $php_version == 8.4 ]]; then
	apt install -y php$php_version libapache2-mod-php$php_version php$php_version-mysql \
	    php$php_version-cli php$php_version-common php$php_version-fpm php$php_version-soap php$php_version-gd \
	    php$php_version-opcache php$php_version-mbstring php$php_version-zip \
	    php$php_version-bcmath php$php_version-intl php$php_version-xml php$php_version-curl \
	    php$php_version-imap php$php_version-ldap php$php_version-gmp php$php_version-redis php$php_version-snmp
else
	echo -e "\n$red Unsupported PHP version: $php_version. Supported versions are 8.1, 8.2, 8.3, 8.4. $reset\n"
	exit 1
fi

if [[ $? != 0 ]]; then
	step_fail "PHP-$php_version installation"
	exit 1
fi

step_done "PHP-$php_version installation"

# Installing ionCube Loader

step_start "Installing ionCube Loader for PHP-$php_version"

ext_dir=$(php -r "echo ini_get('extension_dir');")
ioncube_so="ioncube_loader_lin_$php_version.so"

wget -q -O /tmp/ioncube_loaders_lin_x86-64.tar.gz http://downloads3.ioncube.com/loader_downloads/ioncube_loaders_lin_x86-64.tar.gz

if [[ $? != 0 ]]; then
	step_fail "ionCube Loader download"
else
	tar -xzf /tmp/ioncube_loaders_lin_x86-64.tar.gz -C /tmp

	if [[ ! -f /tmp/ioncube/$ioncube_so ]]; then
		echo -e "\n$red ionCube Loader is not available for PHP-$php_version. Skipping ionCube installation. $reset\n"
	else
		cp /tmp/ioncube/$ioncube_so $ext_dir/

		# ionCube must be the first zend_extension PHP loads, and conf.d/mods-available
		# ini files are always scanned after the main php.ini, so phpenmod priorities
		# can never put it first. Append it after line 2 of each SAPI's php.ini instead,
		# removing any line from a previous run first so re-running stays idempotent.
		for sapi in apache2 cli fpm; do
			ini="/etc/php/$php_version/$sapi/php.ini"
			if [[ -f $ini ]]; then
				sed -i "\|zend_extension.*ioncube_loader|d" "$ini"
				sed -i "2 a zend_extension = \"$ext_dir/$ioncube_so\"" "$ini"
			fi
		done

		step_done "ionCube Loader installation"
	fi

	rm -rf /tmp/ioncube /tmp/ioncube_loaders_lin_x86-64.tar.gz
fi

# Installing HTML to PDF Plugin

step_start "Installing HTML to PDF plugin (wkhtmltopdf)"

# Detect the running Ubuntu codename instead of assuming "focal", so the
# right prebuilt wkhtmltopdf package is picked on 20.04, 22.04, 24.04 etc.
# wkhtmltopdf 0.12.6-1 only ships bionic/focal/jammy builds; jammy's build
# links against libssl3 (present on jammy and every later release), so it
# is used as the compatible fallback for jammy, noble, and beyond.
distro_codename=$(. /etc/os-release; echo "$VERSION_CODENAME")

case "$distro_codename" in
	bionic) wkhtml_codename="bionic" ;;
	focal) wkhtml_codename="focal" ;;
	*) wkhtml_codename="jammy" ;;
esac

wget "https://github.com/wkhtmltopdf/packaging/releases/download/0.12.6-1/wkhtmltox_0.12.6-1.${wkhtml_codename}_amd64.deb" -P /var/www/

if [[ $? != 0 ]]; then
	step_fail "HTML to PDF plugin download"
	echo -e "$yellow Falling back to the distro's wkhtmltopdf package. $reset"

	apt-get install -y wkhtmltopdf

	if [[ $? != 0 ]]; then
		step_fail "HTML to PDF plugin installation (apt fallback)"
	else
		step_done "HTML to PDF plugin installation (apt fallback)"
	fi
else
	dpkg -i "/var/www/wkhtmltox_0.12.6-1.${wkhtml_codename}_amd64.deb"

	apt --fix-broken install -y
	fix_broken_status=$?

	rm -f "/var/www/wkhtmltox_0.12.6-1.${wkhtml_codename}_amd64.deb"

	if [[ $fix_broken_status != 0 ]]; then
		step_fail "HTML to PDF plugin installation"
	else
		step_done "HTML to PDF plugin installation"
	fi
fi

# Installing Composer latest version

step_start "Installing the latest version of Composer"

php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');"

expected_signature="$(curl -sS https://composer.github.io/installer.sig)"
actual_signature="$(php -r "echo hash_file('sha384', 'composer-setup.php');")"

if [[ "$expected_signature" != "$actual_signature" ]]; then
	step_fail "Composer installer signature verification"
	rm -f composer-setup.php
	exit 1
fi

php composer-setup.php

if [[ $? != 0 ]]; then
	step_fail "Composer installation"
	exit 1
fi

rm -f composer-setup.php
mv composer.phar /usr/bin/composer

step_done "Composer installation"

# Generating SSL certificaes

step_start "Generating self-signed SSL certificates for $domain_name"

mkdir -p /etc/apache2/ssl
openssl ecparam -out /etc/apache2/ssl/faveoroot.key -name prime256v1 -genkey
openssl req -new -sha256 -key /etc/apache2/ssl/faveoroot.key -out /etc/apache2/ssl/faveoroot.csr -subj "/C=/ST=/L=/O=/OU=/CN="
openssl x509 -req -sha256 -days 7300 -in /etc/apache2/ssl/faveoroot.csr -signkey /etc/apache2/ssl/faveoroot.key -out /etc/apache2/ssl/faveorootCA.crt
openssl ecparam -out /etc/apache2/ssl/private.key -name prime256v1 -genkey
openssl req -new -sha256 -key /etc/apache2/ssl/private.key -out /etc/apache2/ssl/faveolocal.csr -subj "/C=IN/ST=Karnataka/L=Bangalore/O=Ladybird Web Solutions Pvt Ltd/OU=Development Team/CN=$domain_name"
openssl x509 -req -in /etc/apache2/ssl/faveolocal.csr -CA  /etc/apache2/ssl/faveorootCA.crt -CAkey /etc/apache2/ssl/faveoroot.key -CAcreateserial -out /etc/apache2/ssl/faveolocal.crt -days 7300 -sha256
openssl x509 -in /etc/apache2/ssl/faveolocal.crt -text -noout

cp /etc/apache2/ssl/faveorootCA.crt /usr/local/share/ca-certificates/

echo "127.0.0.1 $domain_name" >> /etc/hosts

update-ca-certificates

if [[ $? -eq 0 ]]; then
	step_done "SSL certificate generation for $domain_name"
else
	step_fail "SSL certificate generation for $domain_name"
	exit 1
fi

# Installing Redis and Supervisor

step_start "Installing Redis server"

apt-get install redis-server -y

if [[ $? != 0 ]]; then
	step_fail "Redis server installation"
	exit 1
fi

systemctl start redis-server
systemctl enable redis-server

step_done "Redis server installation"

step_start "Installing Supervisor"

apt-get install supervisor -y

if [[ $? != 0 ]]; then
	step_fail "Supervisor installation"
	exit 1
fi

systemctl enable supervisor
systemctl start supervisor

touch /etc/supervisor/conf.d/faveo-worker.conf
touch /home/supervisor-example-conf-file
cat <<EOF > /home/supervisor-example-conf-file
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
EOF

step_done "Supervisor installation and worker template setup"

# Installing PHPMYADMIN

step_start "Downloading and configuring phpMyAdmin"

wget https://files.phpmyadmin.net/phpMyAdmin/5.2.3/phpMyAdmin-5.2.3-all-languages.zip -P /usr/share/

if [[ $? != 0 ]]; then
	step_fail "phpMyAdmin download"
	exit 1
fi

unzip /usr/share/phpMyAdmin-5.2.3-all-languages.zip -d /usr/share

mv /usr/share/phpMyAdmin-5.2.3-all-languages /usr/share/phpmyadmin

rm -f /usr/share/phpMyAdmin-5.2.3-all-languages.zip

mkdir -p /usr/share/phpmyadmin/tmp

chown -R www-data:www-data /usr/share/phpmyadmin

chmod 777 /usr/share/phpmyadmin/tmp

cat <<EOF > /etc/apache2/conf-available/phpmyadmin.conf
Alias /phpmyadmin /usr/share/phpmyadmin
Alias /phpMyAdmin /usr/share/phpmyadmin

<Directory /usr/share/phpmyadmin/>
   AddDefaultCharset UTF-8
   <IfModule mod_authz_core.c>
      <RequireAny>
      Require all granted
     </RequireAny>
   </IfModule>
</Directory>

<Directory /usr/share/phpmyadmin/setup/>
   <IfModule mod_authz_core.c>
     <RequireAny>
       Require all granted
     </RequireAny>
   </IfModule>
</Directory>
EOF

step_done "phpMyAdmin configuration"

# Creating Index file for LAMP setup

step_start "Creating the LAMP welcome page and Apache virtual host"

cat <<EOF > /var/www/html/index.html
<!doctype html>
<html lang="eng">
<head>
    <title>Faveo welcome page</title>
    <link rel="stylesheet" href="https://use.fontawesome.com/releases/v5.7.0/css/all.css">


    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.2.0/dist/css/bootstrap.min.css" rel="stylesheet" >
    <script src="https://cdn.jsdelivr.net/npm/jquery@3.6.0/dist/jquery.slim.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/popper.js@1.16.1/dist/umd/popper.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@4.6.1/dist/js/bootstrap.bundle.min.js"></script>

    <style>
        h3{
            text-align: center;
            margin-top: 0%;

            font-size: 55px;
            color:steelblue;
            text-shadow: 3px 3px lightblue;
            font-family:  Serif;
        }
        p{
            margin-left: 350px;
            color:lightblue;
        }
        img {
            margin-top: 0%;
            width: 100px;
            height: 50px;
            margin-right: 100%;

        }
        h4{
            margin-bottom: 10px;
            font-size: 20px;
            color:green;
            text-shadow: 2px 2px lightblue;
            margin-right: 300px;

            font-family: Serif;
            }

        .cod{
            text-align: center;
            margin-top:10%;

            font-size: 19px;
            color:black;

            font-family:  Serif;

        }


    </style>


</head>


<body >
<div class="container content ">
    <img src="https://upload.wikimedia.org/wikipedia/commons/b/b1/Faveo_Logo.png" class="img-thumbnail float-right img"  alt="faveo img" >
    <h3> Welcome to Faveo Helpdesk Development Environment </h3>
    <div class="row">
        <div class="col-sm-6 ">
            <img src="https://assets.hongkiat.com/uploads/mean-vs-lamp-stacks/01-lamp-stack-tech-clouds.jpg?v2"  class="rounded-circle float-right pic" alt="lamp" style="margin-right:20px; margin-top:0px; width:500px;height:500px;">
        </div>
<br>
<div class="col-sm-6">
<br>
    <h4>Your Domain Name : https://$domain_name</h4><br>
    <h4> Your PHPMyAdmin URL : https://$domain_name/phpmyadmin</h4><br>
    <h4>  Your Database Username: root</h4><br>
    <h4>Database Root Password: $db_root_pw</h4><br>
    <h4>Web Server Root Directory: /var/www/html</h4><br>
    <h4>Supervisor configuration file: /etc/supervisor/conf.d/faveo-worker.conf</h4><br>
    <h4>Supervisor configuration example file: /home/supervisor-example-conf-file</h4><br>
    <h4>Please copy and change the supervisor configuration example file with your actual Faveo root directory to the supervisor configuration file</h4><br>
    <h5 class="cod"><i> &nbsp&nbsp
        &nbsp&nbsp &nbsp&nbsp   Contact DevOps Team to configure license for PhpStorm IDE.</i></h5>
    <h5 class="cod"><i> &nbsp&nbsp
        &nbsp&nbsp &nbsp&nbsp   Contact your Team Leader for further Assistant. Happy Coding!!</i></h5>

</div>
</div>
</div>
</body>
</html>
EOF

cat <<EOF  >/etc/apache2/sites-available/faveo-ssl.conf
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
    ServerName  $domain_name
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
    SSLCertificateChainFile /etc/apache2/ssl/faveorootCA.crt
</VirtualHost>
</IfModule>
EOF

step_done "Welcome page and virtual host creation"

# Tuning PHP runtime settings

step_start "Applying PHP runtime configuration (uploads, memory, execution time)"

for sapi in fpm cli apache2; do
	sed -i -e 's/^file_uploads =.*/file_uploads = On/' \
	       -e 's/^allow_url_fopen =.*/allow_url_fopen = On/' \
	       -e 's/^short_open_tag =.*/short_open_tag = On/' \
	       -e 's/^memory_limit =.*/memory_limit = 256M/' \
	       -e 's/^;cgi.fix_pathinfo=1.*/cgi.fix_pathinfo = 0/' \
	       -e 's/^upload_max_filesize =.*/upload_max_filesize = 100M/' \
	       -e 's/^post_max_size =.*/post_max_size = 100M/' \
	       -e 's/^max_execution_time =.*/max_execution_time = 360/' \
	       /etc/php/$php_version/$sapi/php.ini
done

step_done "PHP runtime configuration"

# Enabling Apache modules and finalizing the site.

step_start "Enabling Apache modules and activating the Faveo virtual host"

a2enmod rewrite
a2enmod ssl
a2enmod proxy_fcgi setenvif
a2dissite 000-default.conf
a2ensite faveo-ssl.conf
a2enconf php$php_version-fpm
a2enconf phpmyadmin

systemctl restart php$php_version-fpm

if [[ $? != 0 ]]; then
	step_fail "PHP-FPM restart"
	exit 1
fi

systemctl restart apache2

if [[ $? != 0 ]]; then
	step_fail "Apache2 restart"
	exit 1
fi

step_done "Apache and PHP-FPM configuration"

echo "Your URL: https://$domain_name" >> /var/www/credentials.txt
echo "phpMyAdmin URL: https://$domain_name/phpmyadmin" >> /var/www/credentials.txt
echo "Database Username: root" >> /var/www/credentials.txt
echo "Database Password: $db_root_pw" >> /var/www/credentials.txt

echo -e "\n"
echo "$yellow ######################################################################### $reset"
echo -e "\n"
echo "$green You will find the below details saved in a file name $reset $skyblue credentials.txt under /var/www/credentials.txt $reset"
echo "$green Use the same Database Credentials to login to phpMyAdmin  $reset"
echo "$green Faveo Development Environment installed successfully. Visit $reset $skyblue https://$domain_name from your browser. $reset"
echo "$green Please save the following credentials. $reset"
echo "$green phpMyAdmin URL: $reset $skyblue https://$domain_name/phpmyadmin $reset"
echo "$green Database Username:$reset $skyblue root $reset"
echo "$green Database root password: $reset $skyblue $db_root_pw $reset"
echo "$green Web server Root Directory path: $reset $skyblue /var/www/html $reset"
echo -e "\n"
echo "#########################################################################"
