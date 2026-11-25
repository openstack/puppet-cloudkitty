require 'spec_helper'

describe 'cloudkitty::api' do

  let :params do
    { :service_name => 'httpd' }
  end

  let :pre_condition do
    <<-EOS
    include apache
    class { 'cloudkitty': }
    class { 'cloudkitty::keystone::authtoken':
      password => 'a_big_secret',
    }
EOS
   end

  shared_examples 'cloudkitty-api' do
    context 'with defaults' do
      it { is_expected.to contain_class('cloudkitty') }
      it { is_expected.to contain_class('cloudkitty::params') }
      it { is_expected.to contain_class('cloudkitty::deps') }
      it { is_expected.to contain_class('cloudkitty::policy') }

      it 'configures defaults' do
        is_expected.to contain_cloudkitty_config('api/pecan_debug').with_value('<SERVICE DEFAULT>')
        is_expected.to contain_oslo__middleware('cloudkitty_config').with(
          :enable_proxy_headers_parsing => '<SERVICE DEFAULT>',
          :max_request_body_size        => '<SERVICE DEFAULT>',
        )
      end

      it 'installs cloudkitty-api package' do
        is_expected.to contain_package('cloudkitty-api').with(
          :ensure => 'present',
          :name   => platform_params[:api_package_name],
          :tag    => ['openstack', 'cloudkitty-package'],
        )
      end
    end

    context 'with parameters'
      before do
        params.merge!({
          :pecan_debug                  => false,
          :enable_proxy_headers_parsing => true,
          :max_request_body_size        => 102400,
        })
      end

      it 'configures overridden values' do
        is_expected.to contain_cloudkitty_config('api/pecan_debug').with_value(params[:pecan_debug])
        is_expected.to contain_oslo__middleware('cloudkitty_config').with(
          :enable_proxy_headers_parsing => params[:enable_proxy_headers_parsing],
          :max_request_body_size        => params[:max_request_body_size],
        )
      end
    end
  end

  shared_examples 'cloudkitty-api with standalone service' do
    let :params do
      {}
    end

    [{:enabled => true}, {:enabled => false}].each do |param_hash|
      context "when service should be #{param_hash[:enabled] ? 'enabled' : 'disabled'}" do
        before do
          params.merge!(param_hash)
        end

        it 'configures cloudkitty-api service' do
          is_expected.to contain_service('cloudkitty-api').with(
            :ensure     => params[:enabled] ? 'running' : 'stopped',
            :name       => platform_params[:api_service_name],
            :enable     => params[:enabled],
            :hasstatus  => true,
            :hasrestart => true,
            :tag        => 'cloudkitty-service',
          )
        end
      end
    end

    context 'with disabled service management' do
      before do
        params.merge!({
          :manage_service => false,
          :enabled        => false
        })
      end

      it 'should not configure cloudkitty-api service' do
        is_expected.to_not contain_service('cloudkitty-api')
      end
    end

    context 'when running cloudkitty-api in wsgi' do
      before do
        params.merge!({ :service_name => 'httpd' })
      end

      it 'configures cloudkitty-api service with Apache' do
        is_expected.to contain_service('cloudkitty-api').with(
          :ensure => 'stopped',
          :name   => platform_params[:api_service_name],
          :enable => false,
          :tag    => 'cloudkitty-service',
        )
      end
    end

  on_supported_os({
    :supported_os => OSDefaults.get_supported_os
  }).each do |os,facts|
    context "on #{os}" do
      let (:facts) do
        facts.merge!(OSDefaults.get_facts())
      end

      let :platform_params do
        case facts[:os]['family']
        when 'Debian'
          { :api_package_name => 'cloudkitty-api',
            :api_service_name => 'cloudkitty-api' }
        when 'RedHat'
          { :api_package_name => 'openstack-cloudkitty-api' }
        end
      end

      if facts[:os]['family'] == 'Debian'
        it_behaves_like 'cloudkitty-api with standalone service'
      end
      it_behaves_like 'cloudkitty-api'
    end
  end
end
