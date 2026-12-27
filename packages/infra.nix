{
	fetchurl,
	lib,
	runCommand,
	stdenv,
	sums,
}:
let
	name = "infra-${stdenv.hostPlatform.parsed.cpu.name}";

	# SHA256SUMS lines are "<hash>  <name>"
	hashes = lib.listToAttrs (
		map (line: lib.nameValuePair (lib.last (lib.splitString " " line)) (lib.head (lib.splitString " " line))) (
			lib.filter (line: line != "") (lib.splitString "\n" (builtins.readFile sums))
		)
	);

	bin = fetchurl {
		url = "https://github.com/ebrahim37/infra/releases/download/latest/${name}";
		sha256 = hashes.${name} or (throw "infra: no release binary ${name}");
	};
in
runCommand "infra" {
	meta = {
		description = "Homelab infrastructure CLI";
		homepage = "https://github.com/ebrahim37/infra";
		license = lib.licenses.mit;
		mainProgram = "infra";
		platforms = [
			"aarch64-linux"
			"x86_64-linux"
		];
		sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
	};
} ''
	install -Dm755 ${bin} $out/bin/infra
''
