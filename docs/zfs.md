# BSDRunner ZFS

BSDRunner includes a small ZFS control surface for a single FreeBSD laptop. It is intentionally focused on everyday snapshot work, not disk replacement, pool creation, replication, or storage-array administration.

Launch it with:

```sh
sh ~/.config/bsdrunner/scripts/bsdrunner-zfs.sh
```

The first version shows:

- pool health and free space
- filesystem and volume datasets
- selected dataset details, including native ZFS encryption status and key metadata
- create a child filesystem dataset under the selected parent
- delete a selected filesystem or volume after typing its full name
- recent snapshots
- create snapshot for the selected dataset
- optionally create snapshots recursively from the confirmation prompt
- a top `Snapshots` mode button for the selected dataset
- context-sensitive right rail for dataset management or snapshot actions
- roll back to or destroy snapshots from the snapshot-browse view

Actions are handled by `bsdrunner-zfs-backend.sh`, which wraps `zfs` and `zpool`. Dataset creation, snapshot creation, recursive snapshot creation, rollback, and deletion use `mdo` when it is available.

Dataset creation is intentionally narrow: select an existing filesystem dataset
as the parent, choose a relative child name or path, optionally set a small
allow-list of common ZFS properties, then confirm. Blank or `inherit` options
are omitted so ZFS uses the parent/default behavior. BSDRunner runs:

```sh
zfs create -p [-o property=value ...] PARENT/CHILD[/GRANDCHILD...]
```

The UI includes quick-fill names such as `jails` and `data`, but the action is
generic and can create any ordinary child dataset with a conservative name.
Nested names such as `jails/dan` are allowed; missing intermediate datasets are
created automatically by `zfs create -p`.
Supported creation-time properties are `mountpoint`, `quota`, `reservation`,
`compression`, `atime`, and `recordsize`. BSDRunner validates these before
calling `zfs create`; it does not pass arbitrary property strings through.

**Delete Dataset** requires the full dataset name in the confirmation dialog.
It checks for child datasets and snapshots, checks system and home mountpoints,
and runs a non-recursive ZFS dry run before deleting. It never uses forced or
recursive deletion. Pool roots, boot-environment datasets, and mounted or swap
volumes in use are rejected. Remove dependents separately only after reviewing
them; deleting a dataset permanently removes its contents.

Snapshot labels are optional. If left blank, BSDRunner creates a timestamped label such as `bsdrunner-20260601-143000`. Manual labels may contain letters, numbers, dots, underscores, and hyphens.

Recursive snapshots use `zfs snapshot -r` and apply to the selected dataset plus descendants.

The center pane defaults to dataset details. Click `Snapshots` in the top
summary area to browse snapshots for the selected dataset; the right rail then
switches to snapshot creation and snapshot actions. Selecting a dataset returns
the right rail to dataset management. Rollback and destroy remain
confirmation-gated because they can discard work or remove recovery points.

The **New Encrypted Dataset** control creates a single child dataset with
AES-256-GCM and a passphrase supplied through standard input. It creates a new
encryption root; existing data and snapshots are not converted. Save the
passphrase securely: it cannot be recovered. The new filesystem may require
permission changes before a normal user can write to it.
Optionally set a maximum size such as `50G`. This quota includes child
datasets and snapshots; it does not reserve space, and parent quotas still
apply. Leave it blank for no additional limit on the new dataset.

Select a passphrase-based encryption root with `keylocation=prompt` to unlock
or lock it. Unlock loads the key and mounts the selected filesystem when its
mountpoint and `canmount` permit it; child filesystems are not automatically
mounted. Lock unmounts the selected filesystem without force and unloads the
key. Mounted descendants must be unmounted first; active system and home
datasets are excluded. If an unload fails after unmounting, BSDRunner attempts
to remount the filesystem and reports the result. A loaded key can make all
datasets inheriting it accessible, even when individual filesystems are not
mounted. `none`, `legacy`, and `canmount=off` filesystems require their normal
separate mount management.

BSDRunner displays `encryption`, `keystatus`, `keyformat`, `keylocation`,
`encryptionroot`, and `pbkdf2iters`. It does not change keys, automatically
unlock at boot, migrate existing data, or securely erase old plaintext copies.
Encryption does not protect an unlocked dataset from a process that can read
it, and dataset names and some metadata remain visible. Backups and snapshots
made before encryption must be protected separately.

On a FreeBSD test machine with `mdo`, this optional integration test creates
and removes a disposable file-backed pool in `/tmp`:

```sh
sh scripts/test-zfs-encryption-live.sh
```
