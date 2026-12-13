# LearnHarness desktop app — upstream only ships AppImage/.deb, so wrap the
# AppImage in an FHS env. Bump `version` + `hash` on release; in-app updates
# are disabled here because the store is read-only.
{
  lib,
  fetchurl,
  appimageTools,
}:

let
  pname = "learnharness";
  version = "0.8.0";

  src = fetchurl {
    url = "https://github.com/amosblomqvist/learnharness/releases/download/v${version}/LearnHarness-${version}-x86_64.AppImage";
    hash = "sha256-r3ibkQGXV3fXKaoE120msGuNsU86vNiuoVhVfGFPoLo=";
  };

  # Same derivation appimageTools.wrapType2 extracts internally, so this is free.
  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm444 ${contents}/learnharness.desktop \
      $out/share/applications/learnharness.desktop
    substituteInPlace $out/share/applications/learnharness.desktop \
      --replace-fail "Exec=AppRun" "Exec=learnharness"

    install -Dm444 ${contents}/usr/share/icons/hicolor/512x512/apps/learnharness.png \
      $out/share/icons/hicolor/512x512/apps/learnharness.png
  '';

  meta = with lib; {
    description = "Agent harness for learning: adaptive teaching, practice, and a persistent knowledge graph";
    homepage = "https://learnharness.ai";
    downloadPage = "https://github.com/amosblomqvist/learnharness/releases";
    license = licenses.agpl3Only;
    sourceProvenance = [ sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "learnharness";
  };
}
