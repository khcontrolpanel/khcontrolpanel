#!/bin/bash

# Function Description
# Manual upgrade script from Nginx + Apache2 + PHP-FPM to Nginx + PHP-FPM

#----------------------------------------------------------#
#                    Variable&Function                     #
#----------------------------------------------------------#

# Includes
# shellcheck source=/etc/khcontrolpanel/khcontrolpanel.conf
source /etc/khcontrolpanel/khcontrolpanel.conf
# shellcheck source=/usr/local/khcontrolpanel/func/main.sh
source $KHCP/func/main.sh
# shellcheck source=/usr/local/khcontrolpanel/conf/khcontrolpanel.conf
source $KHCP/conf/khcontrolpanel.conf

#----------------------------------------------------------#
#                    Verifications                         #
#----------------------------------------------------------#

if [ "$WEB_BACKEND" != "php-fpm" ]; then
	check_result "$E_NOTEXIST" "PHP-FPM is not enabled" > /dev/null
	exit 1
fi

if [ "$WEB_SYSTEM" != "apache2" ]; then
	check_result "$E_NOTEXIST" "Apache2 is not enabled" > /dev/null
	exit 1
fi

#----------------------------------------------------------#
#                       Action                             #
#----------------------------------------------------------#

# Remove apache2 from config
sed -i "/^WEB_PORT/d" $KHCP/conf/khcontrolpanel.conf $KHCP/conf/defaults/khcontrolpanel.conf
sed -i "/^WEB_SSL/d" $KHCP/conf/khcontrolpanel.conf $KHCP/conf/defaults/khcontrolpanel.conf
sed -i "/^WEB_SSL_PORT/d" $KHCP/conf/khcontrolpanel.conf $KHCP/conf/defaults/khcontrolpanel.conf
sed -i "/^WEB_RGROUPS/d" $KHCP/conf/khcontrolpanel.conf $KHCP/conf/defaults/khcontrolpanel.conf
sed -i "/^WEB_SYSTEM/d" $KHCP/conf/khcontrolpanel.conf $KHCP/conf/defaults/khcontrolpanel.conf

# Remove nginx (proxy) from config
sed -i "/^PROXY_PORT/d" $KHCP/conf/khcontrolpanel.conf $KHCP/conf/defaults/khcontrolpanel.conf
sed -i "/^PROXY_SSL_PORT/d" $KHCP/conf/khcontrolpanel.conf $KHCP/conf/defaults/khcontrolpanel.conf
sed -i "/^PROXY_SYSTEM/d" $KHCP/conf/khcontrolpanel.conf $KHCP/conf/defaults/khcontrolpanel.conf

# Add Nginx settings to config
echo "WEB_PORT='80'" >> $KHCP/conf/khcontrolpanel.conf
echo "WEB_SSL='openssl'" >> $KHCP/conf/khcontrolpanel.conf
echo "WEB_SSL_PORT='443'" >> $KHCP/conf/khcontrolpanel.conf
echo "WEB_SYSTEM='nginx'" >> $KHCP/conf/khcontrolpanel.conf

# Add Nginx settings to config
echo "WEB_PORT='80'" >> $KHCP/conf/defaults/khcontrolpanel.conf
echo "WEB_SSL='openssl'" >> $KHCP/conf/defaults/khcontrolpanel.conf
echo "WEB_SSL_PORT='443'" >> $KHCP/conf/defaults/khcontrolpanel.conf
echo "WEB_SYSTEM='nginx'" >> $KHCP/conf/defaults/khcontrolpanel.conf

rm $KHCP/conf/defaults/khcontrolpanel.conf
cp $KHCP/conf/khcontrolpanel.conf $KHCP/conf/defaults/khcontrolpanel.conf

# Rebuild web config

for user in $($BIN/v-list-users plain | cut -f1); do
	echo $user
	for domain in $($BIN/v-list-web-domains $user plain | cut -f1); do
		$BIN/v-change-web-domain-tpl $user $domain 'default'
		$BIN/v-rebuild-web-domain $user $domain no
	done
done

systemctl restart nginx
