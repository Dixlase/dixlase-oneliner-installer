# VPS / cloud VM install

> Recommended path for self-hosting Dixlase. Examples below assume Ubuntu 24.04 LTS, whose `mariadb-server` is 10.11; adapt the package names for your distribution. Dixlase needs MariaDB 10.11+ or MySQL 8.4+, so on Ubuntu 22.04 (MariaDB 10.6) install MariaDB from the vendor's own repository instead.

The one-liner handles the application bootstrap (download, dependencies, key generation, permissions, storage link). The webserver, PHP runtime, and database still need to be set up separately on the host.

## 1. Provision the OS prerequisites

```bash
# Add the maintained PHP repository on Ubuntu / Debian
sudo add-apt-repository ppa:ondrej/php -y
sudo apt update

# PHP 8.3 + the extensions install.php requires
sudo apt install -y \
    php8.3 php8.3-{cli,fpm,common,mbstring,xml,curl,gd,bcmath,sqlite3,zip} \
    php8.3-pdo php8.3-mysql

# Composer
curl -sS https://getcomposer.org/installer | php
sudo mv composer.phar /usr/local/bin/composer

# Nginx + MariaDB
sudo apt install -y nginx mariadb-server unzip
sudo mysql_secure_installation
```

CentOS / RHEL / Alma: use `remi-php83` plus `dnf install php php-{cli,fpm,mbstring,...}`. Arch: `pacman -S php php-fpm composer nginx mariadb`.

## 2. Create the application user and target directory

Running the installer as a dedicated unprivileged user is strongly recommended.

```bash
sudo useradd --system --create-home --shell /bin/bash dixlase
sudo mkdir -p /var/www/dixlase
sudo chown dixlase:dixlase /var/www/dixlase
```

## 3. Run the one-liner

```bash
sudo -iu dixlase bash -lc '
    curl -sS https://install.dixlase.net | php -- --dir=/var/www/dixlase
'
```

No GitHub token is needed. If the server shares its IP address with other installs and hits GitHub's anonymous API limit, put `GITHUB_TOKEN=github_pat_xxx` in front of `php` (see [Optional GitHub token](../README.md#optional-github-token)).

Without `--dir`, the installer creates a `dixlase/` subdirectory in the current directory, so pass the path explicitly. The one-liner is for the first install only: run again over an existing site, it stops without changing anything (see [Updating Dixlase later](#updating-dixlase-later)).

## 4. Create the database

```bash
sudo mysql <<'SQL'
CREATE DATABASE dixlase CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'dixlase'@'localhost' IDENTIFIED BY 'change-me';
GRANT ALL PRIVILEGES ON dixlase.* TO 'dixlase'@'localhost';
FLUSH PRIVILEGES;
SQL

# Update the .env with the credentials
sudo -iu dixlase sed -i.bak \
    -e 's/^DB_HOST=.*/DB_HOST=127.0.0.1/' \
    -e 's/^DB_DATABASE=.*/DB_DATABASE=dixlase/' \
    -e 's/^DB_USERNAME=.*/DB_USERNAME=dixlase/' \
    -e 's/^DB_PASSWORD=.*/DB_PASSWORD=change-me/' \
    /var/www/dixlase/.env

sudo -iu dixlase php /var/www/dixlase/artisan migrate --force
```

## 5. Configure Nginx + PHP-FPM

The site's files belong to `dixlase`, and PHP has to write them (`.env`, `storage/`, and the code itself during a core update). The distribution's default PHP-FPM pool runs as `www-data`, which cannot, and the site would answer with a 500. Give the site a pool of its own that runs as `dixlase`; `listen.owner` and `listen.group` let nginx open the socket:

```bash
sudo tee /etc/php/8.3/fpm/pool.d/dixlase.conf >/dev/null <<'CONF'
[dixlase]
user = dixlase
group = dixlase
listen = /run/php/php8.3-fpm-dixlase.sock
listen.owner = www-data
listen.group = www-data
pm = dynamic
pm.max_children = 10
pm.start_servers = 2
pm.min_spare_servers = 1
pm.max_spare_servers = 3
CONF
sudo php-fpm8.3 -t && sudo systemctl reload php8.3-fpm
```

Add `/etc/nginx/sites-available/dixlase.conf`. Until the install wizard in step 7 is finished, whoever opens the site first can create the admin account, so the vhost only lets your own IP address through for now (replace `203.0.113.10`; check it with `curl -s https://ifconfig.me` from your own machine):

```nginx
server {
    listen 80;
    server_name dixlase.example.com;

    root /var/www/dixlase/public;
    index index.php;

    client_max_body_size 20M;

    add_header X-Frame-Options SAMEORIGIN always;
    add_header X-Content-Type-Options nosniff always;
    add_header Referrer-Policy strict-origin-when-cross-origin always;

    location / {
        # Remove after the install wizard is finished (step 7)
        allow 203.0.113.10;
        deny all;

        try_files $uri $uri/ /index.php?$query_string;
    }

    location ~ \.php$ {
        # Remove after the install wizard is finished (step 7)
        allow 203.0.113.10;
        deny all;

        include fastcgi_params;
        fastcgi_pass unix:/run/php/php8.3-fpm-dixlase.sock;
        fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
        # Core updates can exceed nginx's default 60s; allow PHP's 300s.
        fastcgi_read_timeout 300s;
    }

    location ~ /\.(?!well-known) {
        deny all;
    }
}
```

Enable and reload:

```bash
sudo ln -s /etc/nginx/sites-available/dixlase.conf /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
```

## 6. Add HTTPS with Let's Encrypt

```bash
sudo apt install -y certbot python3-certbot-nginx
sudo certbot --nginx -d dixlase.example.com
# certbot will rewrite the vhost to listen on 443 and renew the cert via cron
```

## 7. First-time setup in the browser

Open `https://dixlase.example.com` — the Dixlase install wizard takes over:

1. Confirm the database connection
2. Create the initial admin account
3. Set the mail server — the details of an SMTP server or an external mail service (it can be left for later, but two-factor authentication cannot be turned on until mail is set up and tested)

When the wizard is finished, remove the `allow` / `deny` lines from both locations and reload nginx:

```bash
sudo nano /etc/nginx/sites-available/dixlase.conf   # delete the allow/deny lines
sudo nginx -t && sudo systemctl reload nginx
```

Instead of the browser, you can also finish setup from the shell before step 5 with `sudo -iu dixlase php /var/www/dixlase/artisan dls:install` (add `--help` for its options); then the vhost needs no IP restriction.

Run every `artisan` command as `dixlase`, never as root: a root run leaves root-owned files, such as the day's log, that the site cannot write afterwards.

## Hardening checklist (post-install)

- File permissions: keep ownership at `dixlase:dixlase` and give nginx's user (`www-data`) no write access; PHP runs as `dixlase` and needs to write the code for core updates from the admin panel
- `sudo systemctl enable --now php8.3-fpm nginx mariadb`
- `ufw allow 'Nginx Full' && ufw enable` (or your distribution's firewall)
- Fail2ban or CrowdSec for SSH + HTTP brute-force protection
- Set up backups: `mysqldump` of the DB + `storage/app/` tree
- Add a non-root systemd unit for the Laravel queue if you use queues:
  `php artisan queue:work` as a `systemd` service running as `dixlase`
- Add a Laravel scheduler cron: `* * * * * cd /var/www/dixlase && php artisan schedule:run >> /dev/null 2>&1` (run as `dixlase`)

## Updating Dixlase later

The one-liner is for *initial* install; run over an existing site, it refuses. Update the core with `php artisan dls:core:update` (as the app user), or deal with composer + git directly:

```bash
# 1) As the app user: enter maintenance, update code, migrate.
sudo -iu dixlase bash -lc '
    cd /var/www/dixlase
    php artisan down
    composer update --no-dev --optimize-autoloader
    php artisan migrate --force
'

# 2) As root: reload PHP-FPM so opcache and the realpath cache drop the old
#    code instead of serving stale/half-swapped files after the swap.
sudo systemctl reload php8.3-fpm

# 3) As the app user: lift maintenance.
sudo -iu dixlase bash -lc 'cd /var/www/dixlase && php artisan up'
```

Updating Dixlase does not update PHP. Apply PHP security releases separately — see [Keeping PHP up to date](./index.md#keeping-php-up-to-date).
