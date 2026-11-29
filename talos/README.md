# Bootstrap

Run all commands from `talos/` directory.

1. Prepare age keys:

   ```bash
   age-keygen -o ~/.config/sops/age/keys.txt   # skip if the key already exists
   export SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt
   ```

   Make sure `../.sops.yaml` has a rule for `talos/secrets\.yaml$` with age public key.

2. Generate secrets (skip if `secrets.yaml` already exists). The file is written encrypted by SOPS:

   ```bash
   topf secrets
   ```

3. Render machine configs to `output/` (git-ignored, contains **plaintext secrets**):

   ```bash
   topf render
   ```

4. Generate talosconfig:

   ```bash
   topf talosconfig > talosconfig
   export TALOSCONFIG=talosconfig
   ```

5. Boot each node from the Talos ISO and apply its config in maintenance mode, using the temporary DHCP IP shown on the node console:

   ```bash
   talosctl apply-config -i -f output/talos-01.yaml -e <dhcp-ip> -n <dhcp-ip>
   talosctl apply-config -i -f output/talos-02.yaml -e <dhcp-ip> -n <dhcp-ip>
   talosctl apply-config -i -f output/talos-03.yaml -e <dhcp-ip> -n <dhcp-ip>
   ```

   Nodes install Talos and come back on their static IPs from `topf.yaml`.

6. Bootstrap etcd once, on the first control-plane node only:

   ```bash
   talosctl bootstrap -e 192.168.100.21 -n 192.168.100.21
   ```

7. Get kubeconfig and verify:

   ```bash
   topf kubeconfig > kubeconfig
   export KUBECONFIG=kubeconfig
   kubectl get nodes
   talosctl get members
   ```

8. Remove rendered configs:

   ```bash
   rm -rf output/
   ```

## Day-2 operations

```bash
topf apply      # apply patch changes (shows diff, asks for confirmation)
topf upgrade    # upgrade Talos to talosVersion from topf.yaml
sops secrets.yaml   # edit secrets
```

`talosconfig`, `kubeconfig` and `output/` are git-ignored.
