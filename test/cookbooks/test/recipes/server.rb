# frozen_string_literal: true

%w(share1 share2 share3).each do |share|
  directory "/tmp/#{share}"
end

%w(user1 user2 user3).each do |user_name|
  group user_name if platform_family?('suse')
  user user_name
end

nfs_server 'default' do
  manage_idmap true
  manage_lockd false
end

nfs_export '/tmp/share1' do
  network '127.0.0.1'
  anonuser 'user1'
  anongroup 'user1'
end

nfs_export '/tmp/share2' do
  network '127.0.0.1'
  anonuser 'user2'
  anongroup 'user2'
end

nfs_export '/tmp/share3' do
  network '127.0.0.1'
  anonuser 'user3'
  anongroup 'user3'
end

# Exercise replacement without exposing a wildcard export on the server.
file '/tmp/test-exports' do
  content "/tmp/share1 *(rw,sync,root_squash)\n"
  action :create_if_missing
end

file '/tmp/export-updated' do
  action :nothing
end

nfs_export 'replace wildcard export' do
  directory '/tmp/share1'
  network '*'
  exports_file '/tmp/test-exports'
  unique true
  notifies :create, 'file[/tmp/export-updated]', :immediately
end

file '/tmp/client-exports' do
  content "/tmp/share1 client(ro) other(rw)\n"
  action :create_if_missing
end

link '/tmp/client-exports-link' do
  to '/tmp/client-exports'
end

nfs_export 'remove one client' do
  directory '/tmp/share1'
  network 'client'
  exports_file '/tmp/client-exports-link'
  action :delete_network
end
