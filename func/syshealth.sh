#!/bin/bash

#===========================================================================#
#                                                                           #
# KhControlPanel - System Health Check and Repair Function Library    #
#                                                                           #
#===========================================================================#

# Read known configuration keys from $KHCP/conf/defaults/$system.conf
function read_kv_config_file() {
	local system=$1

	if [ ! -f "$KHCP/conf/defaults/$system.conf" ]; then
		write_kv_config_file $system
	fi
	while read -r str; do
		echo "$str"
	done < <(cat $KHCP/conf/defaults/$system.conf)
	unset system
}

# Write known configuration keys to $KHCP/conf/defaults/
function write_kv_config_file() {
	# Ensure configuration directory exists
	if [ ! -d "$KHCP/conf/defaults/" ]; then
		mkdir "$KHCP/conf/defaults/"
	fi

	# Remove previous known good configuration
	if [ -f "$KHCP/conf/defaults/$system.conf" ]; then
		rm -f $KHCP/conf/defaults/$system.conf
	fi

	touch $KHCP/conf/defaults/$system.conf
	for key in $known_keys; do
		echo $key >> $KHCP/conf/defaults/$system.conf
	done
}

# Sanitize configuration input
function sanitize_config_file() {
	local system=$1
	known_keys=$(read_kv_config_file "$system")
	for key in $known_keys; do
		unset $key
	done
}

# Update list of known keys for web.conf files
function syshealth_update_web_config_format() {

	# WEB DOMAINS
	# Create array of known keys in configuration file
	system="web"
	known_keys="DOMAIN IP IP6 CUSTOM_DOCROOT CUSTOM_PHPROOT FASTCGI_CACHE FASTCGI_DURATION ALIAS TPL SSL SSL_FORCE SSL_HSTS SSL_HOME SSL_HTTP3 LETSENCRYPT FTP_USER FTP_MD5 FTP_PATH BACKEND PROXY PROXY_EXT STATS STATS_USER STATS_CRYPT REDIRECT REDIRECT_CODE AUTH_USER AUTH_HASH SUSPENDED TIME DATE"
	write_kv_config_file
	unset system
	unset known_keys
}

# Update list of known keys for dns.conf files
function syshealth_update_dns_config_format() {

	# DNS DOMAINS
	# Create array of known keys in configuration file
	system="dns"
	known_keys="DOMAIN IP IP6 TPL TTL EXP SOA SERIAL SRC RECORDS DNSSEC KEY SLAVE MASTER SUSPENDED TIME DATE"
	write_kv_config_file
	unset system
	unset known_keys

	# DNS RECORDS
	system="dns_records"
	known_keys="ID RECORD TYPE PRIORITY VALUE SUSPENDED TIME DATE TTL"
	write_kv_config_file
	unset system
	unset known_keys
}

# Update list of known keys for mail.conf files
function syshealth_update_mail_config_format() {

	# MAIL DOMAINS
	# Create array of known keys in configuration file
	system="mail"
	known_keys="DOMAIN ANTIVIRUS ANTISPAM DKIM DKIM_SELECTOR WEBMAIL SSL SSL_HTTP3 LETSENCRYPT CATCHALL ACCOUNTS RATE_LIMIT REJECT U_DISK SUSPENDED TIME DATE"
	write_kv_config_file
	unset system
	unset known_keys
}

function syshealth_update_mail_account_config_format() {
	# MAIL ACCOUNTS
	system="mail_accounts"
	known_keys="ACCOUNT ALIAS AUTOREPLY FWD FWD_ONLY MD5 QUOTA RATE_LIMIT U_DISK SUSPENDED TIME DATE"
	write_kv_config_file
	unset system
	unset known_keys
}

# Update list of known keys for user.conf files
function syshealth_update_user_config_format() {

	# USER CONFIGURATION
	# Create array of known keys in configuration file
	system="user"
	known_keys="NAME PACKAGE CONTACT CRON_REPORTS MD5 RKEY TWOFA QRCODE PHPCLI ROLE SUSPENDED SUSPENDED_USERS SUSPENDED_WEB SUSPENDED_DNS SUSPENDED_MAIL SUSPENDED_DB SUSPENDED_CRON IP_AVAIL IP_OWNED U_USERS U_DISK U_DISK_DIRS U_DISK_WEB U_DISK_MAIL U_DISK_DB U_BANDWIDTH U_WEB_DOMAINS U_WEB_SSL U_WEB_ALIASES U_DNS_DOMAINS U_DNS_RECORDS U_MAIL_DKIM U_MAIL_DKIM U_MAIL_ACCOUNTS U_MAIL_DOMAINS U_MAIL_SSL U_DATABASES U_CRON_JOBS U_BACKUPS U_BACKUPS_INCREMENTAL BACKUPS_INCREMENTAL LANGUAGE THEME NOTIFICATIONS PREF_UI_SORT TIME DATE"
	write_kv_config_file
	unset system
	unset known_keys

	# CRON JOB CONFIGURATION
	# Create array of known keys in configuration file
	system="cron"
	known_keys="JOB MIN HOUR DAY MONTH WDAY CMD SUSPENDED TIME DATE"
	write_kv_config_file
	unset system
	unset known_keys
}

# Update list of known keys for db.conf files
function syshealth_update_db_config_format() {

	# DATABASE CONFIGURATION
	# Create array of known keys in configuration file
	system="db"
	known_keys="DB DBUSER MD5 HOST TYPE CHARSET U_DISK SUSPENDED TIME DATE"
	write_kv_config_file
	unset system
	unset known_keys
}

# Update list of known keys for ip.conf files
function syshealth_update_ip_config_format() {

	# IP ADDRESS
	# Create array of known keys in configuration file
	system="ip"
	known_keys="OWNER STATUS NAME U_SYS_USERS U_WEB_DOMAINS INTERFACE NETMASK NAT TIME DATE VERSION"
	write_kv_config_file
	unset system
	unset known_keys
}

# Repair web domain configuration
function syshealth_repair_web_config() {
	system="web"
	sanitize_config_file "$system"
	get_domain_values 'web'
	prev="DOMAIN"
	for key in $known_keys; do
		if [ -z "$key" ]; then
			add_object_key 'web' 'DOMAIN' "$domain" "$key" "$prev"
		fi
		prev=$key
	done
}

function syshealth_repair_mail_config() {
	system="mail"
	sanitize_config_file "$system"
	get_domain_values 'mail'
	prev="DOMAIN"
	# Repair missing keys in existing mail configurations. DKIM_SELECTOR was
	# added as a new configuration option, so it may be missing from existing
	# configurations. Use the next defined key (or the previous one) to insert
	# the missing key in the correct position.
	for key in $known_keys; do
		if [ -z "${!key}" ]; then
			next=""
			seen=""
			for k in $known_keys; do
				if [ "$k" = "$key" ]; then
					seen=yes
					continue
				fi
				if [ -n "$seen" ] && [ -n "${!k+x}" ]; then
					next=$k
					break
				fi
			done
			if [ -n "$next" ]; then
				add_object_key 'mail' 'DOMAIN' "$domain" "$key" "$next"
			else
				add_object_key 'mail' 'DOMAIN' "$domain" "$key" "$prev"
			fi
		fi
		prev=$key
	done
}

function syshealth_repair_dns_config() {
	system="dns"
	sanitize_config_file "$system"
	get_domain_values 'dns'
	prev="DOMAIN"
	for key in $known_keys; do
		if [ -z "${!key}" ]; then
			add_object_key 'dns' 'DOMAIN' "$domain" "$key" "$prev"
		fi
		prev=$key
	done
}

function syshealth_repair_mail_account_config() {
	system="mail_accounts"
	sanitize_config_file "$system"
	get_object_values "mail/$domain" 'ACCOUNT' "$account"
	prev="ACCOUNT"
	for key in $known_keys; do
		if [ -z "${!key}" ]; then
			add_object_key "mail/$domain" 'ACCOUNT' "$account" "$key" "$prev"
		fi
		prev=$key
	done
}

function syshealth_update_system_config_format() {
	# SYSTEM CONFIGURATION
	# Create array of known keys in configuration file
	system="system"
	known_keys="ANTISPAM_SYSTEM ANTIVIRUS_SYSTEM API_ALLOWED_IP API_SYSTEM BACKEND_PORT BACKUP_GZIP BACKUP_MODE BACKUP_SYSTEM CRON_SYSTEM DB_PMA_ALIAS DB_SYSTEM DISK_QUOTA DNS_SYSTEM ENFORCE_SUBDOMAIN_OWNERSHIP FILE_MANAGER FIREWALL_EXTENSION FIREWALL_SYSTEM FTP_SYSTEM IMAP_SYSTEM INACTIVE_SESSION_TIMEOUT LANGUAGE LOGIN_STYLE MAIL_SYSTEM PROXY_PORT PROXY_SSL_PORT PROXY_SYSTEM RELEASE_BRANCH STATS_SYSTEM THEME UPDATE_HOSTNAME_SSL UPGRADE_SEND_EMAIL UPGRADE_SEND_EMAIL_LOG WEB_BACKEND WEBMAIL_ALIAS WEBMAIL_SYSTEM WEB_PORT WEB_RGROUPS WEB_SSL WEB_SSL_PORT WEB_SYSTEM WEB_TERMINAL WEB_TERMINAL_PORT VERSION DISABLE_IP_CHECK"
	write_kv_config_file
	unset system
	unset known_keys
}

# Restore System Configuration
# Replaces $KHCP/conf/khcontrolpanel.conf with "known good defaults" file ($KHCP/conf/defaults/khcontrolpanel.conf)
function syshealth_restore_system_config() {
	if [ -f "$KHCP/conf/defaults/khcontrolpanel.conf" ]; then
		mv $KHCP/conf/khcontrolpanel.conf $KHCP/conf/khcontrolpanel.conf.old
		cp $KHCP/conf/defaults/khcontrolpanel.conf $KHCP/conf/khcontrolpanel.conf
		rm -f $KHCP/conf/khcontrolpanel.conf.old
	else
		echo "ERROR: System default configuration file not found, aborting."
		exit 1
	fi
}

function check_key_exists() {
	grep -e "^$1=" $KHCP/conf/khcontrolpanel.conf
}

# Repair System Configuration
# Adds missing variables to $KHCP/conf/khcontrolpanel.conf with safe default values
function syshealth_repair_system_config() {
	# Release branch
	if [[ -z $(check_key_exists 'RELEASE_BRANCH') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: RELEASE_BRANCH ('release')"
		$BIN/v-change-sys-config-value 'RELEASE_BRANCH' 'release'
	fi
	# Webmail alias
	if [ -n "$IMAP_SYSTEM" ]; then
		if [[ -z $(check_key_exists 'WEBMAIL_ALIAS') ]]; then
			echo "[ ! ] Adding missing variable to khcontrolpanel.conf: WEBMAIL_ALIAS ('webmail')"
			$BIN/v-change-sys-config-value 'WEBMAIL_ALIAS' 'webmail'
		fi
	fi

	# phpMyAdmin/phpPgAdmin alias
	if [ -n "$DB_SYSTEM" ]; then
		if [ "$DB_SYSTEM" = "mysql" ]; then
			if [[ -z $(check_key_exists 'DB_PMA_ALIAS') ]]; then
				echo "[ ! ] Adding missing variable to khcontrolpanel.conf: DB_PMA_ALIAS ('phpmyadmin)"
				$BIN/v-change-sys-config-value 'DB_PMA_ALIAS' 'phpmyadmin'
			fi
		fi
		if [ "$DB_SYSTEM" = "pgsql" ]; then
			if [[ -z $(check_key_exists 'DB_PGA_ALIAS') ]]; then
				echo "[ ! ] Adding missing variable to khcontrolpanel.conf: DB_PGA_ALIAS ('phppgadmin')"
				$BIN/v-change-sys-config-value 'DB_PGA_ALIAS' 'phppgadmin'
			fi
		fi
	fi

	# Backup compression level
	if [[ -z $(check_key_exists 'BACKUP_GZIP') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: BACKUP_GZIP ('4')"
		$BIN/v-change-sys-config-value 'BACKUP_GZIP' '4'
	fi

	# Theme
	if [[ -z $(check_key_exists 'THEME') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: THEME ('dark')"
		$BIN/v-change-sys-config-value 'THEME' 'dark'
	fi

	# Default language
	if [[ -z $(check_key_exists 'LANGUAGE') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: LANGUAGE ('en')"
		$BIN/v-change-sys-language 'LANGUAGE' 'en'
	fi

	# Disk Quota
	if [[ -z $(check_key_exists 'DISK_QUOTA') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: DISK_QUOTA ('no')"
		$BIN/v-change-sys-config-value 'DISK_QUOTA' 'no'
	fi

	# CRON daemon
	if [[ -z $(check_key_exists 'CRON_SYSTEM') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: CRON_SYSTEM ('cron')"
		$BIN/v-change-sys-config-value 'CRON_SYSTEM' 'cron'
	fi

	# Backend port
	if [[ -z $(check_key_exists 'BACKEND_PORT') ]]; then
		ORIGINAL_PORT=$(sed -ne "/listen/{s/.*listen[^0-9]*\([0-9][0-9]*\)[ \t]*ssl\;/\1/p;q}" "$KHCP/nginx/conf/nginx.conf")
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: BACKEND_PORT ('$ORIGINAL_PORT')"
		$BIN/v-change-sys-config-value 'BACKEND_PORT' $ORIGINAL_PORT
	fi

	# Upgrade: Send email notification
	if [[ -z $(check_key_exists 'UPGRADE_SEND_EMAIL') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: UPGRADE_SEND_EMAIL ('true')"
		$BIN/v-change-sys-config-value 'UPGRADE_SEND_EMAIL' 'true'
	fi

	# Upgrade: Send email notification
	if [[ -z $(check_key_exists 'UPGRADE_SEND_EMAIL_LOG') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: UPGRADE_SEND_EMAIL_LOG ('false')"
		$BIN/v-change-sys-config-value 'UPGRADE_SEND_EMAIL_LOG' 'false'
	fi

	# File Manager
	if [[ -z $(check_key_exists 'FILE_MANAGER') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: FILE_MANAGER ('true')"
		$BIN/v-add-sys-filemanager quiet
	fi

	# Support for ZSTD / GZIP Change
	if [[ -z $(check_key_exists 'BACKUP_MODE') ]]; then
		echo "[ ! ] Setting zstd backup compression type as default..."
		$BIN/v-change-sys-config-value "BACKUP_MODE" "zstd"
	fi

	# Login style switcher
	if [[ -z $(check_key_exists 'LOGIN_STYLE') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: LOGIN_STYLE ('default')"
		$BIN/v-change-sys-config-value "LOGIN_STYLE" "default"
	fi

	# Webmail clients
	if [[ -z $(check_key_exists 'WEBMAIL_SYSTEM') ]]; then
		if [ -d "/var/lib/roundcube" ]; then
			echo "[ ! ] Adding missing variable to khcontrolpanel.conf: WEBMAIL_SYSTEM ('roundcube')"
			$BIN/v-change-sys-config-value "WEBMAIL_SYSTEM" "roundcube"
		else
			echo "[ ! ] Adding missing variable to khcontrolpanel.conf: WEBMAIL_SYSTEM ('')"
			$BIN/v-change-sys-config-value "WEBMAIL_SYSTEM" ""
		fi
	fi

	# Inactive session timeout
	if [[ -z $(check_key_exists 'INACTIVE_SESSION_TIMEOUT') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: INACTIVE_SESSION_TIMEOUT ('60')"
		$BIN/v-change-sys-config-value "INACTIVE_SESSION_TIMEOUT" "60"
	fi

	# Enforce subdomain ownership
	if [[ -z $(check_key_exists 'ENFORCE_SUBDOMAIN_OWNERSHIP') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: ENFORCE_SUBDOMAIN_OWNERSHIP ('yes')"
		$BIN/v-change-sys-config-value "ENFORCE_SUBDOMAIN_OWNERSHIP" "yes"
	fi

	# API access
	if [[ -z $(check_key_exists 'API_SYSTEM') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: API_SYSTEM ('0')"
		$BIN/v-change-sys-config-value "API_SYSTEM" "0"
	fi

	# Debug mode
	if [[ -z $(check_key_exists 'DEBUG_MODE') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: DEBUG_MODE ('false')"
		$BIN/v-change-sys-config-value "DEBUG_MODE" "false"
	fi
	# Quick install plugin
	if [[ -z $(check_key_exists 'PLUGIN_APP_INSTALLER') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: PLUGIN_APP_INSTALLER ('true')"
		$BIN/v-change-sys-config-value "PLUGIN_APP_INSTALLER" "true"
	fi
	# Web domain applications
	if [[ -z $(check_key_exists 'PLUGIN_WEB_APPS') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: PLUGIN_WEB_APPS ('true')"
		$BIN/v-change-sys-config-value "PLUGIN_WEB_APPS" "true"
	fi
	# Web Terminal
	if [[ -z $(check_key_exists 'WEB_TERMINAL') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: WEB_TERMINAL ('false')"
		$BIN/v-change-sys-config-value "WEB_TERMINAL" "false"
	fi
	if [[ -z $(check_key_exists 'WEB_TERMINAL_PORT') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: WEB_TERMINAL_PORT ('8085')"
		$BIN/v-change-sys-config-value "WEB_TERMINAL_PORT" "8085"
	fi
	# Enable preview mode
	if [[ -z $(check_key_exists 'POLICY_SYSTEM_ENABLE_BACON') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_SYSTEM_ENABLE_BACON ('false')"
		$BIN/v-change-sys-config-value "POLICY_SYSTEM_ENABLE_BACON" "false"
	fi
	# Hide system services
	if [[ -z $(check_key_exists 'POLICY_SYSTEM_HIDE_SERVICES') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_SYSTEM_HIDE_SERVICES ('no')"
		$BIN/v-change-sys-config-value "POLICY_SYSTEM_HIDE_SERVICES" "no"
	fi
	# Password reset
	if [[ -z $(check_key_exists 'POLICY_SYSTEM_PASSWORD_RESET') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_SYSTEM_PASSWORD_RESET ('no')"
		$BIN/v-change-sys-config-value "POLICY_SYSTEM_PASSWORD_RESET" "no"
	fi

	# Theme editor
	if [[ -z $(check_key_exists 'POLICY_USER_CHANGE_THEME') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_USER_CHANGE_THEME ('yes')"
		$BIN/v-change-sys-config-value "POLICY_USER_CHANGE_THEME" "yes"
	fi
	# Protect admin user
	if [[ -z $(check_key_exists 'POLICY_SYSTEM_PROTECTED_ADMIN') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_SYSTEM_PROTECTED_ADMIN ('no')"
		$BIN/v-change-sys-config-value "POLICY_SYSTEM_PROTECTED_ADMIN" "no"
	fi
	# Allow user delete logs
	if [[ -z $(check_key_exists 'POLICY_USER_DELETE_LOGS') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_USER_DELETE_LOGS ('yes')"
		$BIN/v-change-sys-config-value "POLICY_USER_DELETE_LOGS" "yes"
	fi
	# Allow users to delete details
	if [[ -z $(check_key_exists 'POLICY_USER_EDIT_DETAILS') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_USER_EDIT_DETAILS ('yes')"
		$BIN/v-change-sys-config-value "POLICY_USER_EDIT_DETAILS" "yes"
	fi
	# Allow users to edit DNS templates
	if [[ -z $(check_key_exists 'POLICY_USER_EDIT_DNS_TEMPLATES') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_USER_EDIT_DNS_TEMPLATES ('yes')"
		$BIN/v-change-sys-config-value "POLICY_USER_EDIT_DNS_TEMPLATES" "yes"
	fi
	# Allow users to edit web templates
	if [[ -z $(check_key_exists 'POLICY_USER_EDIT_WEB_TEMPLATES') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_USER_EDIT_WEB_TEMPLATES ('yes')"
		$BIN/v-change-sys-config-value "POLICY_USER_EDIT_WEB_TEMPLATES" "yes"
	fi
	# View user logs
	if [[ -z $(check_key_exists 'POLICY_USER_VIEW_LOGS') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_USER_VIEW_LOGS ('yes')"
		$BIN/v-change-sys-config-value "POLICY_USER_VIEW_LOGS" "yes"
	fi
	# Allow users to login (read only) when suspended
	if [[ -z $(check_key_exists 'POLICY_USER_VIEW_SUSPENDED') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_USER_VIEW_SUSPENDED ('no')"
		$BIN/v-change-sys-config-value "POLICY_USER_VIEW_SUSPENDED" "no"
	fi
	# PHPMyadmin SSO key
	if [[ -z $(check_key_exists 'PHPMYADMIN_KEY') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: PHPMYADMIN_KEY ('')"
		$BIN/v-change-sys-config-value "PHPMYADMIN_KEY" ""
	fi
	# Use SMTP server for khcontrolpanel internal mail
	if [[ -z $(check_key_exists 'USE_SERVER_SMTP') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: USE_SERVER_SMTP ('')"
		$BIN/v-change-sys-config-value "USE_SERVER_SMTP" "false"
	fi

	if [[ -z $(check_key_exists 'SERVER_SMTP_PORT') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: SERVER_SMTP_PORT ('')"
		$BIN/v-change-sys-config-value "SERVER_SMTP_PORT" ""
	fi

	if [[ -z $(check_key_exists 'SERVER_SMTP_HOST') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: SERVER_SMTP_HOST ('')"
		$BIN/v-change-sys-config-value "SERVER_SMTP_HOST" ""
	fi

	if [[ -z $(check_key_exists 'SERVER_SMTP_SECURITY') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: SERVER_SMTP_SECURITY ('')"
		$BIN/v-change-sys-config-value "SERVER_SMTP_SECURITY" ""
	fi

	if [[ -z $(check_key_exists 'SERVER_SMTP_USER') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: SERVER_SMTP_USER ('')"
		$BIN/v-change-sys-config-value "SERVER_SMTP_USER" ""
	fi

	if [[ -z $(check_key_exists 'SERVER_SMTP_PASSWD') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: SERVER_SMTP_PASSWD ('')"
		$BIN/v-change-sys-config-value "SERVER_SMTP_PASSWD" ""
	fi

	if [[ -z $(check_key_exists 'SERVER_SMTP_ADDR') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: SERVER_SMTP_ADDR ('')"
		$BIN/v-change-sys-config-value "SERVER_SMTP_ADDR" ""
	fi
	if [[ -z $(check_key_exists 'POLICY_CSRF_STRICTNESS') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_CSRF_STRICTNESS ('')"
		$BIN/v-change-sys-config-value "POLICY_CSRF_STRICTNESS" "1"
	fi
	if [[ -z $(check_key_exists 'DNS_CLUSTER_SYSTEM') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: DNS_CLUSTER_SYSTEM ('khcontrolpanel')"
		$BIN/v-change-sys-config-value "DNS_CLUSTER_SYSTEM" "khcontrolpanel"
	fi
	if [[ -z $(check_key_exists 'DISABLE_IP_CHECK') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: DISABLE_IP_CHECK ('no')"
		$BIN/v-change-sys-config-value "DISABLE_IP_CHECK" "no"
	fi
	if [[ -z $(check_key_exists 'APP_NAME') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: APP_NAME ('KhControlPanel')"
		$BIN/v-change-sys-config-value "APP_NAME" "KhControlPanel"
	fi
	if [[ -z $(check_key_exists 'FROM_NAME') ]]; then
		# Default is always APP_NAME
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: FROM_NAME ('')"
		$BIN/v-change-sys-config-value "FROM_NAME" ""
	fi
	if [[ -z $(check_key_exists 'FROM_EMAIL') ]]; then
		# Default is always noreply@hostname.com
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: FROM_EMAIL ('')"
		$BIN/v-change-sys-config-value "FROM_EMAIL" ""
	fi
	if [[ -z $(check_key_exists 'SUBJECT_EMAIL') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: SUBJECT_EMAIL ('{{subject}}')"
		$BIN/v-change-sys-config-value "SUBJECT_EMAIL" "{{subject}}"
	fi

	if [[ -z $(check_key_exists 'BACKUP_INCREMENTAL') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: BACKUP_INCREMENTAL ('no')"
		$BIN/v-change-sys-config-value "BACKUP_INCREMENTAL" "no"
	fi

	if [[ -z $(check_key_exists 'TITLE') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: TITLE ('{{page}} - {{hostname}} - {{appname}}')"
		$BIN/v-change-sys-config-value "TITLE" "{{page}} - {{hostname}} - {{appname}}"
	fi

	if [[ -z $(check_key_exists 'HIDE_DOCS') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: HIDE_DOCS ('yes')"
		$BIN/v-change-sys-config-value "HIDE_DOCS" "yes"
	fi

	if [[ -z $(check_key_exists 'POLICY_SYNC_ERROR_DOCUMENTS') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_SYNC_ERROR_DOCUMENTS ('yes')"
		$BIN/v-change-sys-config-value "POLICY_SYNC_ERROR_DOCUMENTS" "yes"
	fi

	if [[ -z $(check_key_exists 'POLICY_SYNC_SKELETON') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_SYNC_SKELETON ('yes')"
		$BIN/v-change-sys-config-value "POLICY_SYNC_SKELETON" "yes"
	fi
	if [[ -z $(check_key_exists 'POLICY_BACKUP_SUSPENDED_USERS') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: POLICY_BACKUP_SUSPENDED_USERS ('no')"
		$BIN/v-change-sys-config-value "POLICY_BACKUP_SUSPENDED_USERS" "no"
	fi
	if [[ -z $(check_key_exists 'ROOT_USER') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: ROOT_USER ('admin')"
		$BIN/v-change-sys-config-value "ROOT_USER" "admin"
	fi
	if [[ -z $(check_key_exists 'DOMAINDIR_WRITABLE') ]]; then
		echo "[ ! ] Adding missing variable to khcontrolpanel.conf: DOMAINDIR_WRITABLE ('no')"
		$BIN/v-change-sys-config-value "DOMAINDIR_WRITABLE" "no"
	fi

	: > "$KHCP/conf/khcontrolpanel.conf.new"

	while IFS='= ' read -r lhs rhs; do
		if [[ ! $lhs =~ ^\ *# && -n $lhs ]]; then
			rhs="${rhs%%#*}"             # Del inline right comments
			rhs="${rhs%"${rhs##*[! ]}"}" # Del trailing spaces
			rhs="${rhs%\'}"              # Del closing string quote
			rhs="${rhs#\'}"              # Del opening string quote
		fi
		check_ckey=$(grep "^$lhs='" "$KHCP/conf/khcontrolpanel.conf.new")
		if [ -z "$check_ckey" ]; then
			echo "$lhs='$rhs'" >> "$KHCP/conf/khcontrolpanel.conf.new"
		else
			sed -i "s|^$lhs=.*|$lhs='$rhs'|g" "$KHCP/conf/khcontrolpanel.conf.new"
		fi
	done < "$KHCP/conf/khcontrolpanel.conf"

	if ! cmp --silent "$KHCP/conf/khcontrolpanel.conf" "$KHCP/conf/khcontrolpanel.conf.new"; then
		echo "[ ! ] Duplicated keys found repair config"
		cp "$KHCP/conf/khcontrolpanel.conf.new" "$KHCP/conf/khcontrolpanel.conf"
	fi
	rm -f "$KHCP/conf/khcontrolpanel.conf.new"

	source_conf "$KHCP/conf/khcontrolpanel.conf"
}

# Repair System Cron Jobs
# Add default cron jobs to "khweb" user account's cron tab
function syshealth_repair_system_cronjobs() {
	min=$(gen_pass '012345' '2')
	hour=$(gen_pass '1234567' '1')
	echo "MAILTO=$email" > /var/spool/cron/crontabs/khweb
	echo "CONTENT_TYPE=\"text/plain; charset=utf-8\"" >> /var/spool/cron/crontabs/khweb
	echo "*/2 * * * * sudo /usr/local/khcontrolpanel/bin/v-update-sys-queue restart" >> /var/spool/cron/crontabs/khweb
	echo "10 00 * * * sudo /usr/local/khcontrolpanel/bin/v-update-sys-queue daily" >> /var/spool/cron/crontabs/khweb
	echo "15 02 * * * sudo /usr/local/khcontrolpanel/bin/v-update-sys-queue disk" >> /var/spool/cron/crontabs/khweb
	echo "10 00 * * * sudo /usr/local/khcontrolpanel/bin/v-update-sys-queue traffic" >> /var/spool/cron/crontabs/khweb
	echo "30 03 * * * sudo /usr/local/khcontrolpanel/bin/v-update-sys-queue webstats" >> /var/spool/cron/crontabs/khweb
	echo "*/5 * * * * sudo /usr/local/khcontrolpanel/bin/v-update-sys-queue backup" >> /var/spool/cron/crontabs/khweb
	echo "10 05 * * * sudo /usr/local/khcontrolpanel/bin/v-backup-users" >> /var/spool/cron/crontabs/khweb
	echo "20 00 * * * sudo /usr/local/khcontrolpanel/bin/v-update-user-stats" >> /var/spool/cron/crontabs/khweb
	echo "*/5 * * * * sudo /usr/local/khcontrolpanel/bin/v-update-sys-rrd" >> /var/spool/cron/crontabs/khweb
	echo "$min $hour * * * sudo /usr/local/khcontrolpanel/bin/v-update-letsencrypt-ssl" >> /var/spool/cron/crontabs/khweb
	echo "41 4 * * * sudo /usr/local/khcontrolpanel/bin/v-update-sys-khcontrolpanel-all" >> /var/spool/cron/crontabs/khweb
}

# Adapt Port Listing in KHCP NGINX Backend
# Activates or deactivates port listing on IPV4 or/and IPV6 network interfaces
function syshealth_adapt_khcontrolpanel_nginx_listen_ports() {
	# Detect "physical" NICs and bond interfaces only (virtual NICs created by Docker, WireGuard etc. are excluded)
	physical_nics="$(ip -d -j link show | jq -r '.[] | if .link_type == "loopback" then empty elif .linkinfo.info_kind == "bond" then .ifname elif .linkinfo.info_kind then empty else .ifname end')"
	if [ -z "$physical_nics" ]; then
		physical_nics="$(ip -d -j link show | jq -r '.[] | if .link_type == "loopback" then empty else .ifname end')"
	fi
	for nic in $physical_nics; do
		if [ -z "$ipv4_scope_global" ]; then
			ipv4_scope_global="$(ip -4 -d -j addr show "$nic" | jq -r '.[] | select(length > 0) | .addr_info[] | if .scope == "global" then .local else empty end')"
		fi
		if [ -z "$ipv6_scope_global" ]; then
			ipv6_scope_global="$(ip -6 -d -j addr show "$nic" | jq -r '.[] | select(length > 0) | .addr_info[] | if .scope == "global" then .local else empty end')"
		fi
	done

	# Adapt port listing in nginx.conf depended on availability of IPV4 and IPV6 network interface
	NGINX_CONF="/usr/local/khcontrolpanel/nginx/conf/nginx.conf"
	if [ -z "$ipv4_scope_global" ]; then
		sed -i 's/^\([ \t]*listen[ \t]*[0-9]\{1,5\}.*\)/#\1/' "$NGINX_CONF"
	else
		sed -i 's/#\([ \t]*listen[ \t]*[0-9]\{1,5\}.*\)/\1/' "$NGINX_CONF"
	fi
	if [ -z "$ipv6_scope_global" ]; then
		sed -i 's/^\([ \t]*listen[ \t]*\[\:\:\]\:[0-9]\{1,5\}.*\)/#\1/' "$NGINX_CONF"
	else
		sed -i 's/#\([ \t]*listen[ \t]*\[\:\:\]\:[0-9]\{1,5\}.*\)/\1/' "$NGINX_CONF"
	fi
}

syshealth_adapt_nginx_resolver() {
	NGINX_CONF="/usr/local/khcontrolpanel/nginx/conf/nginx.conf"
	if grep -qw "1.0.0.1 8.8.4.4 1.1.1.1 8.8.8.8" "$NGINX_CONF"; then
		for nameserver in $(grep -is '^nameserver' /etc/resolv.conf | cut -d' ' -f2 | tr '\r\n' ' ' | xargs); do
			if echo "$nameserver" | grep -Pq "^(\d{1,3}\.){3}\d{1,3}$"; then
				if [ -z "$resolver" ]; then
					resolver="$nameserver"
				else
					resolver="$resolver $nameserver"
				fi
			fi
		done

		# IPv6-only server: use the IPv6 nameservers
		if [ -z "$resolver" ] && [ -z "$(ip -4 addr show scope global 2> /dev/null)" ]; then
			for nameserver in $(grep -is '^nameserver' /etc/resolv.conf | cut -d' ' -f2 | tr '\r\n' ' ' | xargs); do
				if [[ "$nameserver" == *:* ]] && [[ "$nameserver" != *%* ]]; then
					resolver="${resolver:+$resolver }[$nameserver]"
				fi
			done
		fi

		if [ -n "$resolver" ]; then
			sed -i "s/1.0.0.1 8.8.4.4 1.1.1.1 8.8.8.8/$resolver/g" "$NGINX_CONF"
		fi
	fi

	# IPv6-only server: resolve IPv6 addresses as well
	if [ -z "$(ip -4 addr show scope global 2> /dev/null)" ] && [ -n "$(ip -6 addr show scope global 2> /dev/null)" ]; then
		sed -i 's/\(resolver .*\) ipv6=off;/\1;/' "$NGINX_CONF"
	fi
}

# Exim only listens on and sends over IPv6 on IPv6-only servers, outgoing mail
# over IPv6 needs a reverse DNS entry for the address of the server
syshealth_adapt_exim_ipv6() {
	local exim_ipv6_conf="/etc/exim4/khcontrolpanel-ipv6.conf"
	local ipv4_ips ipv6_ips
	if [[ ! "$MAIL_SYSTEM" =~ exim ]] || [ ! -d /etc/exim4 ]; then
		return 0
	fi
	ipv4_ips="$(ls $KHCP/data/ips/ | grep -v ':')"
	ipv6_ips="$(ls $KHCP/data/ips/ | grep ':')"
	if [ -z "$ipv4_ips" ] && [ -n "$ipv6_ips" ]; then
		if [ ! -f "$exim_ipv6_conf" ]; then
			echo "# Added by KhControlPanel, IPv6-only server" > "$exim_ipv6_conf"
			echo "KHCP_IPV6 = yes" >> "$exim_ipv6_conf"
			chmod 644 "$exim_ipv6_conf"
			EXIM_IPV6_CHANGED='yes'
		fi
	elif [ -f "$exim_ipv6_conf" ]; then
		rm -f "$exim_ipv6_conf"
		EXIM_IPV6_CHANGED='yes'
	fi
}

# Ensure ProFTPD AppArmor local rules allow certificates, socket, ~/web listing,
# and capability chown (#6047). Pass --restart to restart proftpd when rules change.
add_proftpd_apparmor_rules() {
	local profile="/etc/apparmor.d/proftpd"
	local rules_file="/etc/apparmor.d/local/proftpd"
	local restart_on_change=false
	local missing=false rule

	PROFTPD_APPARMOR_UPDATED=false
	if [ "${1:-}" = "--restart" ]; then
		restart_on_change=true
	fi

	local -a rules=(
		"# Configuration added by KhControlPanel"
		"/usr/local/khcontrolpanel/ssl/certificate.crt r,"
		"/usr/local/khcontrolpanel/ssl/certificate.key r,"
		"/run/proftpd.sock rw,"
		"@{HOME}/web/ r,"
		"capability chown,"
	)

	if [ ! -f "$rules_file" ]; then
		missing=true
	else
		for rule in "${rules[@]}"; do
			if ! grep -qxF -- "$rule" "$rules_file"; then
				missing=true
				break
			fi
		done
	fi
	[ "$missing" = true ] || return 0

	mkdir -p /etc/apparmor.d/local
	if [ -s "$rules_file" ] && [ -n "$(tail -c 1 "$rules_file")" ]; then
		printf '\n' >> "$rules_file"
	fi
	for rule in "${rules[@]}"; do
		if [ ! -f "$rules_file" ] || ! grep -qxF -- "$rule" "$rules_file"; then
			printf '%s\n' "$rule" >> "$rules_file"
		fi
	done
	chmod 644 "$rules_file"

	echo "[ + ] Updating AppArmor rules for ProFTPd"
	PROFTPD_APPARMOR_UPDATED=true
	if command -v apparmor_parser > /dev/null 2>&1 && [ -f "$profile" ]; then
		apparmor_parser -r "$profile" > /dev/null 2>&1 || true
	fi
	if [ "$restart_on_change" = true ] && command -v systemctl > /dev/null 2>&1; then
		systemctl restart proftpd > /dev/null 2>&1 || true
	fi
}
