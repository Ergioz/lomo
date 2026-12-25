# Finds every object in the checkout from its `object.toml`, so no module list has to be edited when one is added.
#
# Returns `{ objects, homeModules, systemModules }`: the Nix files the manifests name under `[nix]`
# (`home` for Home Manager, `system` for NixOS), to be imported by the flake. Objects nest: a folder
# with its own manifest inside another object's folder is a child object; the part folders
# (`nix/`, `qml/`, ...) are never searched.
{ lib, root }:

let
  partDirs = [ "nix" "qml" "js" "css" "py" "rs" "sh" "data" "seed" "assets" ];

  readObject = dir: {
    inherit dir;
    manifest = builtins.fromTOML (builtins.readFile (dir + "/object.toml"));
  };

  # Objects below `dir`, depth first; `dir` itself is not an object here.
  below = dir:
    lib.concatLists (lib.mapAttrsToList
      (name: type:
        let child = dir + "/${name}"; in
        if type != "directory" || builtins.elem name partDirs || !builtins.pathExists (child + "/object.toml")
        then [ ]
        else [ (readObject child) ] ++ below child)
      (builtins.readDir dir));

  objects =
    [ (readObject (root + "/core")) ]
    ++ lib.optionals (builtins.pathExists (root + "/objects")) (below (root + "/objects"));

  modulesOf = key: lib.concatMap
    (o: lib.optional ((o.manifest.nix or { }) ? ${key}) (o.dir + "/${o.manifest.nix.${key}}"))
    objects;
in
{
  inherit objects;
  homeModules = modulesOf "home";
  systemModules = modulesOf "system";
}
