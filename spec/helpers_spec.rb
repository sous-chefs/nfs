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

  it 'removes exact clients, retaining neighbours, options and comments' do
    text = "/data a(ro) aa(rw) *(ro) # primary\n/data a(rw)\n/data2 a(ro)\n# /data a(ro)\n"
    result = helper.without_export_clients(text, '/data', %w(a *))
    expect(result).to eq("/data aa(rw) # primary\n/data2 a(ro)\n# /data a(ro)\n")
    expect(helper.without_export_clients(result, '/data', %w(a *))).to eq(result)
  end

  it 'preserves comments when the last client goes away' do
    expect(helper.without_export_clients("/a.b host(ro) # note\n/axb host(rw)\n", '/a.b', ['host'])).to eq("# note\n/axb host(rw)\n")
  end

  it 'requires an exact directory token' do
    text = "/data a(ro) b(rw)\n"
    expect(helper.without_export_clients(text, '/data a(ro)', ['b'])).to eq(text)
  end

  it 'refuses to rewrite a continuation' do
    expect { helper.without_export_clients("/data a(ro) \\\n  b(rw)\n", '/data', ['a']) }.to raise_error(Chef::Exceptions::ValidationFailed)
  end

  it 'returns Ubuntu 24.04 nfs.conf client defaults' do
    expect(helper.nfs_client_config_paths).to eq(['/etc/nfs.conf'])
  end

  it 'builds export lines for multiple networks' do
    expect(
      helper.nfs_export_line(
        directory: '/srv/share',
        network: %w(10.0.0.0/8 192.168.1.0/24),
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
