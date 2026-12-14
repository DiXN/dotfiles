{ lib, rustPlatform, qt6, libGL }:

let
  qt = qt6.env "qt-dms-plugins" [ qt6.qtdeclarative ];

  rustPlugin = name: { qmlModule ? null, bin ? null }:
    let
      src = ./${name};
      withQt = qmlModule != null;
    in
    rustPlatform.buildRustPackage ({
      pname = "dms-plugin-${name}";
      version = (lib.importJSON (src + "/plugin.json")).version;
      inherit src;

      cargoRoot = "rust";
      buildAndTestSubdir = "rust";
      cargoLock.lockFile = src + "/rust/Cargo.lock";
      doCheck = false;

      installPhase = ''
        runHook preInstall
        mkdir -p $out
        find . -maxdepth 1 -type f -exec cp -t $out {} +
      '' + lib.optionalString (bin != null) ''
        install -Dm755 $(find target -path '*/release/${bin}' -type f | head -n1) $out/${bin}
      '' + lib.optionalString withQt ''
        mkdir -p $out/${qmlModule}
        qmldir=$(find target -path '*qml_modules/${qmlModule}/qmldir' | head -n1)
        cp $(dirname $qmldir)/{qmldir,plugin.qmltypes} $out/${qmlModule}/
        cp $(find target -path '*/release/lib*.so' ! -path '*/deps/*' ! -path '*/build/*' | head -n1) $out/${qmlModule}/lib${qmlModule}.so
      '' + ''
        runHook postInstall
      '';
    } // lib.optionalAttrs withQt {
      nativeBuildInputs = [ qt ];
      buildInputs = [ qt libGL ];
      QMAKE = "${qt}/bin/qmake";
      dontWrapQtApps = true;
    });
in
{
  cod4 = rustPlugin "cod4" { qmlModule = "Cod4"; };
  govee = rustPlugin "govee" { qmlModule = "Govee"; };
  ampPower = rustPlugin "ampPower" { bin = "ampwatch"; };
  rgbTemp = rustPlugin "rgbTemp" { bin = "msilight"; };
  timeTracker = ./timeTracker;
  yubikeyOath = ./yubikeyOath;
  display = ./display;
}
