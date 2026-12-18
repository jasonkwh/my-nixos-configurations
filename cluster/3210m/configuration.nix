{ config, lib, pkgs, username, ... }:

let
  swapUuid = "aca6a618-c225-4420-b8c8-bd96575c3377";
in
{
  imports = [
    ../common/nixos
  ];

  home-manager.users.${username} = {
    imports = [
      ../common/home
      ./home.nix
    ];
  };

  time.timeZone = "Australia/Melbourne";

  # Legacy-BIOS VAIO; fleet default is systemd-boot/EFI.
  boot = {
    loader = {
      grub = {
        enable = lib.mkForce true;
        device = lib.mkForce "/dev/sda";
      };
      systemd-boot.enable = lib.mkForce false;
      efi.canTouchEfiVariables = lib.mkForce false;
    };
    resumeDevice = "/dev/disk/by-uuid/${swapUuid}";
  };

  # Optimus PRIME offload: HD 4000 (modesetting) drives the Wayland
  # session; GT 640M LE (GK107, 10de:0fd3 Kepler) is render-offload only
  # via legacy 470. videoDrivers still selects those kernel modules —
  # 470 has no Wayland GBM, and newer proprietary drivers dropped Kepler.
  # If lspci shows device id 1140 it's Fermi: switch to legacy_390.
  # Bus IDs from lspci on host.
  services.xserver.videoDrivers = [ "modesetting" "nvidia" ];
  hardware.nvidia = {
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
      intelBusId = "PCI:0:2:0";   # 00:02.0
      nvidiaBusId = "PCI:1:0:0";  # 01:00.0
    };
    package = config.boot.kernelPackages.nvidia_x11_legacy470;
    powerManagement.enable = false;
    nvidiaSettings = false;
    # legacy 470 has no open-kernel-module variant; upstream default (null
    # for driver >= 560) breaks the !open assertion — pin it to false.
    open = lib.mkForce false;
  };
  # Allow unfree NVIDIA driver (license acceptance lives in nixpkgs.config).
  nixpkgs.config.nvidia.acceptLicense = true;

  # Built-in DVD drive.
  users.users.jasonkwh.extraGroups = [ "cdrom" ];

  fileSystems."/" = {
    options = [ "noatime" ];
  };

  swapDevices = lib.mkForce [
    {
      device = "/dev/disk/by-uuid/${swapUuid}";
      discardPolicy = "both";
    }
  ];

  services.thermald.enable = true;
}
