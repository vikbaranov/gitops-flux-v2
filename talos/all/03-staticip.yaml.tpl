apiVersion: v1alpha1
kind: LinkConfig
name: ens18
addresses:
    - address: {{ .Node.IP }}/24
routes:
    - gateway: 192.168.100.1
