# Nix package of the `lomo-ctl` object: builds the crate in `objects/lomo-ctl/rs/` (`nix build .#lomo-ctl`), wrapped with matugen, dconf and procps.
{
  lib,
  rustPlatform,
  makeBinaryWrapper,
  matugen,
  dconf,
  procps,
}:
rustPlatform.buildRustPackage {
  pname = "lomo-ctl";
  version = "0.1.0";

  # `lib.sources.cleanSource` does not exclude the Cargo build directory,
  # so filter `target/` out explicitly to keep the store source small.
  src = lib.cleanSourceWith {
    src = lib.sources.cleanSource ../rs;
    filter = path: _type: !lib.hasSuffix "/target" path;
  };
  cargoLock.lockFile = ../rs/Cargo.lock;

  # `theme import` shells out to matugen; `theme apply` optionally calls
  # dconf and kill (Ghostty reload), so all three must be on PATH at runtime.
  nativeBuildInputs = [ makeBinaryWrapper ];
  postInstall = ''
    wrapProgram $out/bin/lomo-ctl \
      --prefix PATH : ${lib.makeBinPath [ matugen dconf procps ]}
  '';

  # Integration tests need a real matugen and an isolated HOME; run them with
  # `cargo test` in the checkout instead of inside the Nix sandbox.
  doCheck = false;

  meta = {
    description = "Headless theme engine and companion CLI for lomo-shell";
    mainProgram = "lomo-ctl";
    platforms = lib.platforms.linux;
  };
}
