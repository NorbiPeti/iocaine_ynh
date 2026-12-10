#!/bin/bash

#=================================================
# PATHS
#=================================================

nginx_inc_dir="/etc/nginx/conf.d/$app"
nginx_http_conf="/etc/nginx/conf.d/$app.conf"
# This hook runs on each nginx conf regen. Can't use only the app name here because YunoHost removes hooks suffixed with
# $app once the installation is finished.
regen_hook_dir="/etc/yunohost/hooks.d/conf_regen"
regen_hook="$regen_hook_dir/95-nginx_${app}_redirect"

#=================================================
# INSTALL
#=================================================

install_iocaine() {
  # Install Iocaine
  ynh_setup_source --dest_dir="$install_dir/bin"
  chmod u+x "$install_dir/bin/iocaine"
  mkdir -p "$install_dir/conf.d"
  chown -R "$app:www-data" "$install_dir"
  ynh_config_add_systemd

  # Install OpenResty HTTP module
  ynh_setup_source --dest_dir="/tmp/$app/packages/" --source_id=http --full_replace
  ynh_setup_source --dest_dir="/tmp/$app/packages/" --source_id=string
  mkdir -p "$install_dir/packages"
  mv "/tmp/$app/packages/lib/resty" "$install_dir/packages/resty"
}

#=================================================
# SYSTEM CONFIGURATION
#=================================================

install_nginx_files() {
  mkdir -p "$nginx_inc_dir"
  ynh_config_add --template="nginx-http.conf" --destination="$nginx_http_conf"
  ynh_config_add --template="nginx-server.inc" --destination="$nginx_inc_dir/server.inc"
  ynh_config_add --template="check.lua" --destination="$install_dir/check.lua"
  chmod g+r "$install_dir/check.lua"
  chgrp www-data "$install_dir/check.lua"
  if [[ ! -e "$nginx_inc_dir/bypass.map" ]]; then
      cp "$YNH_APP_BASEDIR/conf/bypass.map" "$nginx_inc_dir/bypass.map"
  fi
  chmod 755 "$nginx_inc_dir"
  chmod 644 "$nginx_http_conf" "$nginx_inc_dir"/*
}

remove_nginx_files() {
  ynh_safe_rm "$nginx_inc_dir"
  ynh_safe_rm "$nginx_http_conf"

  if nginx -t 2>/dev/null; then
    ynh_systemctl --service=nginx --action=reload
  else
    ynh_print_warn "Nginx configuration is invalid after removing $app, please fix manually."
  fi
}

#=================================================
# NGINX REGEN-CONF HOOK
#=================================================

install_hook() {
  mkdir -p $regen_hook_dir
  ynh_config_add --template="regen-hook.sh" --destination="$regen_hook"
  ynh_config_add --template="regen-hook.py" --destination="$install_dir/regen-hook.py"
  chmod +x "$regen_hook"
  ynh_hide_warnings nginx -t
  yunohost tools regen-conf nginx
  ynh_systemctl --service=nginx --action=reload
}

remove_hook() {
  ynh_safe_rm "$regen_hook"
  yunohost tools regen-conf nginx
}
