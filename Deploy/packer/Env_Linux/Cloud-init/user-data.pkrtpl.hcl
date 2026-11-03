#cloud-config
autoinstall:
  version: 1
  locale: en_US.UTF-8
  keyboard:
    layout: us
  storage:
    layout:
      name: direct
  identity:
    hostname: ubuntu-template
    username: ubuntu
    # Password = ubuntu
    password: "$6$exDY1mhS4KUYCE/2$zmn9ToZwTKLhCw.b4/b.ZRTIZM30JZ4QrOQ2aOXJ8yk96xpcCof0kxKwuX1kqLG/ygbJ1f8wxED22bTL4F46P0"
  ssh:
    install-server: true
    allow-pw: true
  network:
    version: 2
    ethernets:
      nic:
        match:
          name: "en*"
%{ if static_ip != null ~}
        dhcp4: false
        addresses: ["${static_ip}/${static_prefix}"]
        routes:
          - to: default
            via: ${static_gateway}
        nameservers:
          addresses: [${join(", ", static_dns)}]
%{ else ~}
        dhcp4: true
%{ endif ~}
  late-commands:
    # allow passwordless sudo for the ubuntu user
    - echo 'ubuntu ALL=(ALL) NOPASSWD:ALL' > /target/etc/sudoers.d/ubuntu
    - chmod 440 /target/etc/sudoers.d/ubuntu
    - curtin in-target --target=/target -- apt-get update
    - curtin in-target --target=/target -- apt-get install -y qemu-guest-agent open-vm-tools
    - curtin in-target --target=/target -- systemctl enable qemu-guest-agent open-vm-tools