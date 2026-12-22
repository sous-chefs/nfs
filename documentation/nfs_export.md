# nfs_export

Manages entries in `/etc/exports` and reloads the export table.

## Actions

| Action            | Description                                       |
| ----------------- | ------------------------------------------------- |
| `:create`         | Adds or updates an export line (default)          |
| `:delete_network` | Removes only the exact clients named in `network` |
| `:delete`         | Removes export lines for the directory            |

## Properties

| Property       | Type          | Default           | Description                                        |
| -------------- | ------------- | ----------------- | -------------------------------------------------- |
| `directory`    | String        | name property     | Directory to export                                |
| `network`      | String, Array | required          | Client network, host, or wildcard                  |
| `writeable`    | true, false   | `false`           | Uses `rw` when true, otherwise `ro`                |
| `sync`         | true, false   | `true`            | Uses `sync` when true, otherwise `async`           |
| `options`      | Array         | `['root_squash']` | Additional export options                          |
| `anonuser`     | String        | `nil`             | User name resolved to `anonuid`                    |
| `anongroup`    | String        | `nil`             | Group name resolved to `anongid`                   |
| `unique`       | true, false   | `false`           | Replaces existing directory export lines when true |
| `fsid`         | String        | `root`            | Fedora-only fsid option                            |
| `exports_file` | String        | `/etc/exports`    | Exports file to manage                             |

Supply at least one client. Blank entries and whitespace in client names are rejected and duplicate clients
are rendered once, in their original order. Create anonymous users and groups
before the export. Unknown names stop convergence before the file changes.

## Examples

```ruby
nfs_export '/exports' do
  network '10.0.0.0/8'
  writeable false
  sync true
  options ['no_root_squash']
end
```

```ruby
nfs_export '/exports' do
  network %w(10.0.0.0/8 192.168.1.0/24)
  unique true
end
```

Configure `nfs_server` before declaring exports so the server package provides
`exportfs` when the first change reloads the export table. For an existing
server managed elsewhere, install its NFS utilities first.

Use `unique true` to replace an existing directory entry when options change.
Pass all clients for that directory together in `network`. The default append
mode permits separate entries for the same directory. A wildcard client is
written as `network '*'` and matches every host.

### Remove one client

`delete_network` matches literal client names or CIDRs on single-line
`client(options)` exports. A wildcard matches only the literal `*` entry.
The final client removal drops the directory line. Missing clients are a
no-op. The original `delete` action still removes all entries for a directory.

```ruby
nfs_export '/exports' do
  network '10.0.0.0/8'
  action :delete_network
end
```
