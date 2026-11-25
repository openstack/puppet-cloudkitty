# == Class: cloudkitty::params
#
# Parameters for puppet-cloudkitty
#
class cloudkitty::params {
  include openstacklib::defaults

  $pybasedir = $openstacklib::defaults::pybasedir

  $client_package_name    = 'python3-cloudkittyclient'
  $processor_service_name = 'cloudkitty-processor'
  $user                   = 'cloudkitty'
  $group                  = 'cloudkitty'
  $metrics_yaml           = '/etc/cloudkitty/metrics.yml'

  case $facts['os']['family'] {
    'RedHat': {
      # package names
      $api_package_name              = 'openstack-cloudkitty-api'
      $processor_package_name        = 'openstack-cloudkitty-processor'
      $common_package_name           = 'openstack-cloudkitty-common'
      $api_service_name              = 'cloudkitty-api'
      $cloudkitty_wsgi_script_source = "${pybasedir}/cloudkitty/wsgi/api.py"
      $cloudkitty_wsgi_script_path   = '/var/www/cgi-bin/cloudkitty'
    }
    'Debian': {
      # package names
      $api_package_name              = 'cloudkitty-api'
      $api_service_name              = 'cloudkitty-api'
      $processor_package_name        = 'cloudkitty-processor'
      $common_package_name           = 'cloudkitty-common'
      $cloudkitty_wsgi_script_source = '/usr/bin/cloudkitty-api'
      $cloudkitty_wsgi_script_path   = '/usr/lib/cgi-bin/cloudkitty'
    }
    default: {
      fail("Unsupported osfamily: ${facts['os']['family']}")
    }
  }
}
