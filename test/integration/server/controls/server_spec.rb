# frozen_string_literal: true

include_controls 'default'

control 'nfs-server-01' do
  impact 1.0
  title 'NFS server package and service are installed'

  server_package = os.debian? ? 'nfs-kernel-server' : 'nfs-utils'
  server_service = os.debian? ? 'nfs-kernel-server' : 'nfs-server'

  describe package(server_package) do
    it { should be_installed }
  end

  describe command('command -v exportfs') do
    its('exit_status') { should eq 0 }
  end

  describe service(server_service) do
    it { should be_enabled }
    it { should be_running }
  end
end

control 'nfs-server-02' do
  impact 1.0
  title 'Exports are rendered with anonymous user and group mappings'

  describe file('/etc/exports') do
    it { should exist }
    its('content') { should match(%r{^/tmp/share1 127\.0\.0\.1\(ro,sync,root_squash,anonuid=[0-9]+,anongid=[0-9]+(,fsid=root)?\)$}) }
    its('content') { should match(%r{^/tmp/share2 127\.0\.0\.1\(ro,sync,root_squash,anonuid=[0-9]+,anongid=[0-9]+(,fsid=root)?\)$}) }
    its('content') { should match(%r{^/tmp/share3 127\.0\.0\.1\(ro,sync,root_squash,anonuid=[0-9]+,anongid=[0-9]+(,fsid=root)?\)$}) }
  end
end

control 'nfs-server-03' do
  impact 1.0
  title 'NFS idmap configuration is rendered'

  describe file('/etc/idmapd.conf') do
    it { should exist }
    its('content') { should match(/Nobody-User = nobody/) }
  end
end

control 'nfs-server-04' do
  title 'Changing wildcard export options replaces the original line and notifies the caller'

  describe file('/tmp/test-exports') do
    its('content') { should match(%r{\A/tmp/share1 \*\(ro,sync,root_squash(,fsid=root)?\)\n?\z}) }
  end

  describe file('/tmp/export-updated') do
    it { should exist }
  end
end

control 'nfs-server-05' do
  title 'Only the selected export client is removed'

  describe file('/tmp/client-exports-link') do
    it { should be_symlink }
  end

  describe file('/tmp/client-exports') do
    its('content') { should eq "/tmp/share1 other(rw)\n" }
  end
end
