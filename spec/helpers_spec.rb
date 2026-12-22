# frozen_string_literal: true

require_relative 'spec_helper'

describe Nfs::Cookbook::Helpers do
  let(:helper_class) do
    Class.new do
      include Nfs::Cookbook::Helpers

      attr_accessor :node

      def platform_family?(*families)
        families.include?(node['platform_family'])
      end

      def platform?(*platforms)
        platforms.include?(node['platform'])
      end
    end
  end

  let(:helper) { helper_class.new }

  before do
    helper.node = {
      'platform' => 'ubuntu',
      'platform_family' => 'debian',
      'platform_version' => '24.04',
    }
  end

  it 'returns Ubuntu 24.04 nfs.conf client defaults' do
    expect(helper.nfs_client_config_paths).to eq(['/etc/nfs.conf'])
  end

  let(:export) do
    { directory: '/srv/share', network: '*', writeable: false, sync: true,
      options: [], anonuser: nil, anongroup: nil, fsid: 'root' }
  end

  it 'rejects empty or malformed client lists' do
    [[], '', ['host', ' '], 'host ', "host\nother", [nil]].each do |clients|
      expect { helper.nfs_export_line(**export.merge(network: clients)) }.to raise_error(Chef::Exceptions::ValidationFailed, /network/)
    end
  end

  it 'accepts zero as a resolved UID and GID' do
    allow(Etc).to receive(:passwd).and_yield(Etc::Passwd.new('root', 'x', 0))
    allow(Etc).to receive(:group).and_yield(Etc::Group.new('root', 'x', 0))
    expect(helper.nfs_export_line(**export.merge(anonuser: 'root', anongroup: 'root'))).to include('anonuid=0,anongid=0')
  end

  it 'rejects unknown anonymous identities before building an invalid export' do
    allow(Etc).to receive(:passwd)
    allow(Etc).to receive(:group)
    expect { helper.nfs_export_line(**export.merge(anonuser: 'missing')) }.to raise_error(Chef::Exceptions::ValidationFailed, /user missing/)
    expect { helper.nfs_export_line(**export.merge(anongroup: 'missing')) }.to raise_error(Chef::Exceptions::ValidationFailed, /group missing/)
  end

  it 'builds export lines for multiple networks' do
    expect(
      helper.nfs_export_line(
        directory: '/srv/share',
        network: %w(10.0.0.0/8 192.168.1.0/24 10.0.0.0/8),
        writeable: false,
        sync: true,
        options: ['root_squash'],
        anonuser: nil,
        anongroup: nil,
        fsid: 'root'
      )
    ).to eq('/srv/share 10.0.0.0/8(ro,sync,root_squash) 192.168.1.0/24(ro,sync,root_squash)')
  end
end
