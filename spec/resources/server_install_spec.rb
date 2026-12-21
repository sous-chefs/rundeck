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

    it 'keeps the CLI compatible with Java 8' do
      expect(chef_run.rundeck_dependencies('default').java_version).to eq('8')
      expect(chef_run.rundeck_cli('cli').version).to eq('1.4.3-1')
      expect(chef_run).to render_file('/etc/rundeck/rundeck-config.properties').with_content('MVCC=true')
    end

    context 'with Rundeck 5' do
      recipe do
        rundeck_server_install 'modern' do
          version '5.20.1.20260518-1'
        end
      end

      it 'uses Java 17 with the current CLI' do
        expect(chef_run.rundeck_dependencies('default').java_version).to eq('17')
        expect(chef_run.rundeck_cli('cli').version).to be_nil
        expect(chef_run).to render_file('/etc/rundeck/rundeck-config.properties').with_content('NON_KEYWORDS=MONTH')
        expect(chef_run).to render_file('/etc/rundeck/profile').with_content('log4j2.properties')
      end
    end

    it 'starts rundeckd service' do
      is_expected.to enable_service('rundeckd')
      is_expected.to start_service('rundeckd')
    end
  end
end
