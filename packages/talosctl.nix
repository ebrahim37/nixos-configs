{
	fetchurl,
	lib,
	stdenvNoCC,
}:
let
	pname = "talosctl";
	# keep in sync with infra-template2/talos-version
	version = "1.15.0-beta.1";

	sources = {
		aarch64-linux = fetchurl {
			url = "https://github.com/siderolabs/talos/releases/download/v${version}/talosctl-linux-arm64";
			hash = "sha256-f4XS032jiGrUDouTPcLK/qxq6gaVWDjtlUkV/f/9PwE=";
		};
		x86_64-linux = fetchurl {
			url = "https://github.com/siderolabs/talos/releases/download/v${version}/talosctl-linux-amd64";
			hash = "sha256-JU+dADvfCnK1nyhc3rxNJGNldx6ZAZ3Q9wuAKNghuKM=";
		};
	};

	system = stdenvNoCC.hostPlatform.system;
in
stdenvNoCC.mkDerivation {
	inherit pname version;
	src = sources.${system} or (throw "talosctl: unsupported system ${system}");

	dontUnpack = true;
	installPhase = "install -Dm755 $src $out/bin/talosctl";

	meta = {
		description = "CLI for Talos Linux";
		homepage = "https://github.com/siderolabs/talos";
		license = lib.licenses.mpl20;
		mainProgram = "talosctl";
		platforms = builtins.attrNames sources;
	};
}
