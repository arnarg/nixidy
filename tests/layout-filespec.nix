{
  lib,
  config,
  pkgs,
  ...
}:
let
  layout = config.build.layout.myapp;
  byPath = p: lib.findFirst (s: s.path == p) null layout;

  cmSpec = byPath "myapp/ConfigMap-cm.yaml";
  nsSpec = byPath "myapp/Namespace-myapp.yaml";
  rawSpec = byPath "myapp/layout-extra.yaml";
  widgetSpec = byPath "myapp/Widget-shared.yaml";
  colonSpec = byPath "myapp/Widget-system-aggregate-to-admin.yaml";
in
{
  applications.myapp = {
    namespace = "myapp";
    createNamespace = true; # emits Namespace named "myapp"
    resources.configMaps.cm.data.FOO = "bar";
    extraRawYamls = [ ./fixtures/layout-extra.yaml ];
    yamls = [
      ''
        apiVersion: example.com/v1
        kind: Widget
        metadata:
          name: shared
          namespace: zeta
        ---
        apiVersion: example.com/v1
        kind: Widget
        metadata:
          name: shared
          namespace: alpha
        ---
        apiVersion: example.com/v1
        kind: Widget
        metadata:
          name: system:aggregate-to-admin
          namespace: myapp
      ''
    ];
  };

  test = {
    name = "layout FileSpec seam";
    description = "config.build.layout exposes per-app FileSpecs (path/source/class/rules)";
    assertions = [
      {
        description = "typed ConfigMap -> single-object rendered manifest FileSpec";
        expression = cmSpec;
        assertion =
          s:
          s != null
          && s.source ? rendered
          && lib.length s.source.rendered == 1
          && s.class == "manifests"
          && s.rules == [ ];
      }
      {
        description = "namespace resource classified as namespaces";
        expression = nsSpec;
        assertion = s: s != null && s.class == "namespaces";
      }
      {
        description = "extraRawYamls -> rawFile FileSpec, no rules, no resource";
        expression = rawSpec;
        assertion = s: s != null && s.source ? rawFile && s.rules == [ ] && s.resource == null;
      }
      {
        description = "multi-object group is namespace-sorted in source.rendered";
        expression = widgetSpec;
        assertion =
          s:
          s != null
          &&
            map (o: o.metadata.namespace) s.source.rendered == [
              "alpha"
              "zeta"
            ];
      }
      {
        description = "colons in object names are replaced with dashes in the filename";
        expression = colonSpec;
        assertion = s: s != null;
      }
      {
        description = "single and multi-document files render together";
        expression = pkgs.runCommand "check-layout" { nativeBuildInputs = [ pkgs.yq-go ]; } ''
          cd ${config.build.environmentPackage}
          test "$(yq '.data.FOO' ${cmSpec.path})" = bar
          test "$(yq '.kind' ${nsSpec.path})" = Namespace
          yq '.[] | split_doc' -P <<'EOF' | diff - ${widgetSpec.path}
          ${builtins.toJSON widgetSpec.source.rendered}
          EOF
          cmp ${rawSpec.source.rawFile} ${rawSpec.path}
          touch "$out"
        '';
        assertion = drv: builtins.pathExists drv;
      }
    ];
  };
}
