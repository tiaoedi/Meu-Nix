# Adaptado para o host "myrouter" (ASUS, AMD Ryzen 5 5500, Radeon RX 580 8GB/Polaris).
# Layout real desta máquina (NVMe + LVM fedora_myrouter, UEFI):
#   /         -> LV fedora_myrouter-root   (xfs)  [será reformatado na migração]
#   /home     -> LV fedora_myrouter-home   (xfs)  [PRESERVAR — não formatar]
#   /boot     -> nvme0n1p2 (2G, vfat FAT32, ESP do systemd-boot) [reformatado]
#   nvme0n1p1 -> ESP antiga do Fedora (600M, vfat) — NÃO usada pelo NixOS
#   swap      -> zram (definido em config.nix; não há partição swap)
{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}: {
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot.initrd.availableKernelModules = ["xhci_pci" "ahci" "nvme" "usb_storage" "usbhid" "sd_mod"];
  boot.initrd.kernelModules = [];
  boot.kernelModules = ["kvm-amd"];
  boot.extraModulePackages = [];

  # Root: usa o device mapper (estável mesmo após mkfs.xfs, que muda o UUID).
  fileSystems."/" = {
    device = "/dev/mapper/fedora_myrouter-root";
    fsType = "xfs";
  };

  # Home separado em LV próprio (xfs). NÃO formatar na migração.
  fileSystems."/home" = {
    device = "/dev/mapper/fedora_myrouter-home";
    fsType = "xfs";
  };

  # /boot = ESP do systemd-boot (nvme0n1p2, 2G, FAT32).
  # PARTUUID não muda ao converter o tipo da partição para ESP e formatar vfat.
  fileSystems."/boot" = {
    device = "/dev/disk/by-partuuid/19b97c41-9d95-4d4a-825c-fd2589a23a43";
    fsType = "vfat";
    options = ["fmask=0077" "dmask=0077"];
  };

  # nvme0n1p1 (ESP antiga do Fedora, 600M) NÃO é montada pelo NixOS.

  # Sem swap em disco: zram é habilitado em config.nix.
  swapDevices = [];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
