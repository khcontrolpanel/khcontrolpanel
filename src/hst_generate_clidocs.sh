#!/bin/bash

for file in /usr/local/khcontrolpanel/bin/*; do
	echo "$file" >> ~/khcontrolpanel_cli_help.txt
	[ -f "$file" ] && [ -x "$file" ] && "$file" >> ~/khcontrolpanel_cli_help.txt
done

sed -i 's\/usr/local/khcontrolpanel/bin/\\' ~/khcontrolpanel_cli_help.txt
