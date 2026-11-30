# Bootstrap

Run all commands from `talos/` directory.

1. Prepare age keys:

   ```bash
   age-keygen -o ~/.config/sops/age/keys.txt   # skip if the key already exists
   export SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt
   ```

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
6. Bootstrap etcd once, on the first control-plane node only:

   ```bash
   talosctl bootstrap -e 192.168.100.21 -n 192.168.100.21
   ```

7. Get kubeconfig:

   ```bash
   topf kubeconfig > kubeconfig
   export KUBECONFIG=kubeconfig
   kubectl get nodes
   talosctl get members
   ```

8. Install Cilium:

   Values from the [Talos section of the Cilium docs](https://docs.cilium.io/en/v1.20/installation/k8s-install-helm/):

   ```bash
   kubectl create namespace cilium-system
   kubectl label namespace cilium-system pod-security.kubernetes.io/enforce=privileged

   helm install cilium oci://quay.io/cilium/charts/cilium \
     --version 1.20.5 \
     --namespace cilium-system \
     --set ipam.mode=kubernetes \
     --set kubeProxyReplacement=true \
     --set securityContext.capabilities.ciliumAgent="{CHOWN,KILL,NET_ADMIN,NET_RAW,IPC_LOCK,SYS_ADMIN,SYS_RESOURCE,DAC_OVERRIDE,FOWNER,SETGID,SETUID}" \
     --set securityContext.capabilities.cleanCiliumState="{NET_ADMIN,SYS_ADMIN,SYS_RESOURCE}" \
     --set cgroup.autoMount.enabled=false \
     --set cgroup.hostRoot=/sys/fs/cgroup \
     --set k8sServiceHost=localhost \
     --set k8sServicePort=7445 \
     --set bpf.hostLegacyRouting=true
   ```

9. Create SOPS age secret for Flux (key for `kubernetes/apps/` from `../.sops.yaml`):

   ```bash
   kubectl create namespace flux-system
   kubectl -n flux-system create secret generic sops-age \
     --from-literal=age.agekey="$(cat ~/.config/sops/age/flux.age)"
   ```

10. Bootstrap Flux Operator and Flux Instance:

    ```bash
    helm upgrade --install flux-operator oci://ghcr.io/controlplaneio-fluxcd/charts/flux-operator \
      --namespace flux-system
    kubectl apply -f ../kubernetes/apps/flux-system/flux-instance.yaml
    ```

11. Remove rendered configs:

    ```bash
    rm -rf output/
    ```

## Day-2 operations

```bash
topf apply      # apply patch changes (shows diff, asks for confirmation)
topf upgrade    # upgrade Talos to talosVersion from topf.yaml
sops secrets.yaml   # edit secrets
```
