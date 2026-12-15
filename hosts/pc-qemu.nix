{ ... }:
{
	networking.hostName = "pc-qemu";
	system.stateVersion = "26.05";

	boot = {
		loader.efi.canTouchEfiVariables = false;
		initrd.availableKernelModules = [
			"ahci"
			"ehci_pci"
			"nvme"
			"sd_mod"
			"sr_mod"
			"usb_storage"
			"usbhid"
			"virtio_blk"
			"virtio_gpu"
			"virtio_net"
			"virtio_pci"
			"virtio_scsi"
			"xhci_pci"
		];
		kernelParams = [ "video=Virtual-1:3440x1440@100" ];
		kernelModules = [
			"snd_virtio"
			"virtio_balloon"
			"virtio_console"
			"virtio_gpu"
		];
	};

	services.qemuGuest.enable = true;
	services.fstrim.enable = true;
	boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
	boot.binfmt.preferStaticEmulators = true;
}
