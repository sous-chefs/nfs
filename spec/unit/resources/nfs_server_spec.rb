# frozen_string_literal: true

require_relative '../../spec_helper'

describe 'nfs_server' do
  step_into :nfs_server

  context 'on ubuntu 24.04' do
    platform 'ubuntu', '24.04'

    recipe do
      nfs_server 'default' do
        manage_lockd false
      end
    end

    it { is_expected.not_to render_file('/etc/nfs.conf').with_content(/^vers[234]=/) }
    it 'leaves both lockd sysctls alone when management is disabled' do
      %w(fs.nfs.nlm_tcpport fs.nfs.nlm_udpport).each do |key|
        expect(chef_run).not_to apply_sysctl(key)
      end
    end

    it { is_expected.to install_package('nfs-common') }
    it { is_expected.to install_package('rpcbind') }
    it { is_expected.to install_package('nfs-kernel-server') }
    it { is_expected.to enable_service('rpcbind') }
    it { is_expected.to start_service('rpcbind') }
    it { is_expected.to enable_service('nfs-kernel-server.service') }
    it { is_expected.to start_service('nfs-kernel-server.service') }

    it do
      is_expected.to render_file('/etc/nfs.conf')
        .with_content(/\[nfsd\]\nthreads=8/)
        .with_content(/\[mountd\]\nport=32767/)
    end
  end

  %w(22.04 24.04).each do |version|
    context "with protocol options on Ubuntu #{version}" do
      platform 'ubuntu', version

      recipe do
        nfs_server 'default' do
          manage_lockd false
          nfs_v2 'no'
          nfs_v3 'no'
          nfs_v4 'yes'
        end
      end

      it 'writes supported options in the nfsd section' do
        v2 = version == '22.04' ? "vers2=no\n" : ''
        expect(chef_run).to render_file('/etc/nfs.conf').with_content("[nfsd]\nthreads=8\n#{v2}vers3=no\nvers4=yes\n")
      end
    end
  end

  context 'on debian 12' do
    platform 'debian', '12'

    recipe do
      nfs_server 'default' do
        manage_lockd false
      end
    end

    it { is_expected.to create_template('/etc/default/nfs-common') }

    it do
      is_expected.to render_file('/etc/default/nfs-kernel-server')
        .with_content(/RPCMOUNTDOPTS="-p +32767"/)
        .with_content(/RPCNFSDCOUNT="8"/)
    end
  end

  context 'with idmap enabled' do
    platform 'ubuntu', '24.04'

    recipe do
      nfs_server 'default' do
        manage_idmap true
        manage_lockd false
      end
    end

    it { is_expected.to create_nfs_idmap('server default') }
  end

  context 'action :delete' do
    platform 'ubuntu', '24.04'

    recipe do
      nfs_server 'default' do
        manage_lockd false
        action :delete
      end
    end

    it 'leaves both lockd sysctls alone when management is disabled' do
      %w(fs.nfs.nlm_tcpport fs.nfs.nlm_udpport).each do |key|
        expect(chef_run).not_to remove_sysctl(key)
      end
    end

    it { is_expected.to stop_service('nfs-kernel-server.service') }
    it { is_expected.to disable_service('nfs-kernel-server.service') }
    it { is_expected.to delete_file('/etc/nfs.conf') }
    it { is_expected.to remove_package('nfs-kernel-server') }
    it { is_expected.to remove_package('nfs-common') }
  end
end
