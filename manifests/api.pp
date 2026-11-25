# == Class: cloudkitty::api
#
# Installs & configure the cloudkitty API service
#
# === Parameters
# [*package_ensure*]
#   (Optional) Ensure state for package.
#   Defaults to 'present'.
#
# [*enabled*]
#   (optional) Should the service be enabled.
#   Defaults to 'true'.
#
# [*manage_service*]
#   (optional) Whether the service should be managed by Puppet.
#   Defaults to 'true'.
#
# [*pecan_debug*]
#   (Optional) Toggle Pecan Debug Middleware.
#   Defaults to $facts['os_service_default'].
#
# [*sync_db*]
#   (optional) Run cloudkitty-dbsync command on api nodes after installing the package.
#   Defaults to true.
#
# [*service_name*]
#   (optional) Name of the service that will be providing the
#   server functionality of cloudkitty-api.
#   If the value is 'httpd', this means cloudkitty-api will be a web
#   service, and you must use another class to configure that
#   web service. For example, use class { 'cloudkitty::wsgi::apache'...}
#   to make cloudkitty-api be a web app using apache mod_wsgi.
#   Defaults to $cloudkitty::params::api_service_name
#
# [*enable_proxy_headers_parsing*]
#   (Optional) Enable paste middleware to handle SSL requests through
#   HTTPProxyToWSGI middleware.
#   Defaults to $facts['os_service_default'].
#
# [*max_request_body_size*]
#   (Optional) Set max request body size
#   Defaults to $facts['os_service_default'].
#
# DEPRECATED PARAMETERS
#
# [*host_ip*]
#   (Optional) Host serving the API.
#   Defaults to undef.
#
# [*port*]
#   (Optional) Host port serving the API.
#   Defaults to undef.
#
class cloudkitty::api (
  Stdlib::Ensure::Package $package_ensure = 'present',
  Boolean $manage_service                 = true,
  Boolean $enabled                        = true,
  $pecan_debug                            = $facts['os_service_default'],
  Boolean $sync_db                        = true,
  String[1] $service_name                 = $cloudkitty::params::api_service_name,
  $enable_proxy_headers_parsing           = $facts['os_service_default'],
  $max_request_body_size                  = $facts['os_service_default'],
  # DEPRECATED PARAMETERS
  $host_ip                                = undef,
  $port                                   = undef,
) inherits cloudkitty::params {
  include cloudkitty
  include cloudkitty::deps
  include cloudkitty::policy

  if $host_ip != undef {
    warning('The host_ip parameter is deprecated and has no effect')
  }
  if $port != undef {
    warning('The port parameter is deprecated and has no effect')
  }

  package { 'cloudkitty-api':
    ensure => $package_ensure,
    name   => $cloudkitty::params::api_package_name,
    tag    => ['openstack', 'cloudkitty-package'],
  }

  if $sync_db {
    include cloudkitty::db::sync
  }

  if $manage_service {
    case $service_name {
      'httpd': {
        Service <| title == 'httpd' |> { tag +> 'cloudkitty-service' }

        if $cloudkitty::params::api_service_name {
          service { 'cloudkitty-api':
            ensure => 'stopped',
            name   => $cloudkitty::params::api_service_name,
            enable => false,
            tag    => 'cloudkitty-service',
          }

          # we need to make sure cloudkitty-api is stopped before trying to
          # start apache
          Service['cloudkitty-api'] -> Service['httpd']
        }

        Cloudkitty_api_paste_ini<||> ~> Service['httpd']
      }
      default: {
        $service_ensure = $enabled ? {
          true    => 'running',
          default => 'stopped',
        }

        service { 'cloudkitty-api':
          ensure     => $service_ensure,
          name       => $service_name,
          enable     => $enabled,
          hasstatus  => true,
          hasrestart => true,
          tag        => 'cloudkitty-service',
        }
        Cloudkitty_api_paste_ini<||> ~> Service['cloudkitty-api']
      }
    }
  }

  cloudkitty_config {
    'api/pecan_debug': value => $pecan_debug;
  }

  # TODO(tkajinam): Remove this after 2027.1 release
  cloudkitty_config {
    'api/host_ip': ensure => absent;
    'api/port':    ensure => absent;
  }

  oslo::middleware { 'cloudkitty_config':
    enable_proxy_headers_parsing => $enable_proxy_headers_parsing,
    max_request_body_size        => $max_request_body_size,
  }
}
