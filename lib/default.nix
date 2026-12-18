{ self, lib, ... }:
let
  inherit (lib)
    all
    any
    attrNames
    attrValues
    concatLists
    filter
    filterAttrs
    groupBy
    hasPrefix
    head
    isAttrs
    isList
    last
    length
    mergeAttrsList
    tail
    unique
    zipAttrsWith
    ;

  getHostConfig = configurationName: self.nixosConfigurations.${configurationName}.config;

  copyPathToStore = builtins.filterSource (p: t: true);

  getAsset = assetName: copyPathToStore ../assets/${assetName};

  getFastestRefreshRate =
    host:
    builtins.elemAt (lib.lists.sort (a: b: a > b) (
      lib.mapAttrsToList (_: display: display.refreshRate) host.desktop.displays
    )) 0;

  getAllHosts = hosts: attrValues (mergeAttrsList (attrValues hosts));

  # Slighly modified version of https://stackoverflow.com/a/54505212
  # Under the CC BY-SA 4.0 license: https://creativecommons.org/licenses/by-sa/4.0/
  recursiveMerge =
    attrList:
    let
      inner =
        attrPath:
        zipAttrsWith (
          key: values:
          if tail values == [ ] then
            head values
          else if all isList values then
            unique (concatLists values)
          else if all isAttrs values then
            inner (attrPath ++ [ key ]) values
          else
            last values
        );
    in
    inner [ ] attrList;

  # Whether `path` is inside one of the other `paths`
  isNestedInOtherPath = paths: path: any (otherPath: hasPrefix "${otherPath}/" path) paths;

  # Removes the paths that are inside another path of the list
  filterNestedPaths = paths: filter (path: !isNestedInOtherPath paths path) paths;

  findDuplicates = list: attrNames (filterAttrs (_: v: length v > 1) (groupBy (x: x) list));
in
{
  inherit
    copyPathToStore
    filterNestedPaths
    findDuplicates
    getAsset
    getAllHosts
    getFastestRefreshRate
    getHostConfig
    isNestedInOtherPath
    recursiveMerge
    ;

  backups = import ./backups.nix { inherit lib getHostConfig; };
  constants = import ./constants.nix { };
  http = import ./http.nix { inherit lib; };
  minecraft = import ./minecraft.nix { inherit lib; };
}
