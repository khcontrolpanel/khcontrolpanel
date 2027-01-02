#!/bin/bash

branch=${1-main}

apt -y install curl wget

curl https://raw.githubusercontent.com/khcontrolpanel/khcontrolpanel/$branch/src/hst_autocompile.sh > /tmp/hst_autocompile.sh
chmod +x /tmp/hst_autocompile.sh

mkdir -p /opt/khcontrolpanel

# Building KhControlPanel
if bash /tmp/hst_autocompile.sh --khcontrolpanel --noinstall --keepbuild $branch; then
	cp /tmp/khcontrolpanel-src/deb/*.deb /opt/khcontrolpanel/
fi

# Building PHP
if bash /tmp/hst_autocompile.sh --php --noinstall --keepbuild $branch; then
	cp /tmp/khcontrolpanel-src/deb/*.deb /opt/khcontrolpanel/
fi

# Building NGINX
if bash /tmp/hst_autocompile.sh --nginx --noinstall --keepbuild $branch; then
	cp /tmp/khcontrolpanel-src/deb/*.deb /opt/khcontrolpanel/
fi
