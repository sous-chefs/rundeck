require 'spec_helper'

describe 'rundeck_server_install - RedHat' do
  step_into :rundeck_server_install
  platform 'redhat'

  context 'installs' do
    before do
      allow(::File).to receive(:directory?).and_call_original
      allow(::File).to receive(:directory?).with('/run/systemd/system').and_return(true)
      stubs_for_resource('systemd_unit[rundeckd.service]') do |unit|
        allow(unit).to receive_shell_out('systemctl show -p LoadState --value rundeckd.service', stdout: 'not-found')
      end
    end

    it 'provides a systemd unit when the package has none' do
      is_expected.to create_systemd_unit('rundeckd.service')
    end

    recipe do
      rundeck_server_install 'default'
    end

    it 'creates install directory' do
      is_expected.to create_directory('/var/lib/rundeck').with(
        user: 'rundeck',
        group: 'rundeck'
      )
    end

    it 'starts rundeckd service' do
      is_expected.to enable_service('rundeckd')
      is_expected.to start_service('rundeckd')
    end
  end
end
