{ rustPlatform, pkg-config, alsa-lib, libx11, libxtst, src }:

rustPlatform.buildRustPackage {
  pname = "time_tracker";
  version = "0.1.0";
  src = "${src}/time_tracker";

  cargoLock.lockFile = "${src}/time_tracker/Cargo.lock";
  buildFeatures = [ "psql" ];
  doCheck = false;

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ alsa-lib libx11 libxtst ];

  meta.mainProgram = "time_tracker";
}
