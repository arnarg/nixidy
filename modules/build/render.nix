{ lib, pkgs }:
{
  renderFiles =
    appOutputPath: specs:
    let
      filename =
        spec:
        let
          rel = lib.removePrefix "${appOutputPath}/" spec.path;
        in
        assert lib.assertMsg (
          baseNameOf rel == rel && rel != "" && rel != "." && rel != ".."
        ) "Invalid manifest filename: ${rel}";
        rel;

      # Each single-document file becomes one yq input document keyed by its filename.
      singles = builtins.partition (s: lib.length (s.source.rendered or [ ]) == 1) specs;
      document = s: builtins.toJSON { ${filename s} = builtins.head s.source.rendered; };
      renderOther =
        spec:
        let
          target = lib.escapeShellArg (filename spec);
        in
        if spec.source ? rawFile then
          ''
            cp -- ${lib.escapeShellArg "${spec.source.rawFile}"} ${target}
          ''
        else
          ''
            ${pkgs.yq-go}/bin/yq '.[] | split_doc' -P > ${target} <<'EOF'
            ${builtins.toJSON spec.source.rendered}
            EOF
          '';
    in
    lib.optionalString (singles.right != [ ]) ''
      ${pkgs.yq-go}/bin/yq -P -N --split-exp key '.[]' <<'EOF'
      ${lib.concatMapStringsSep "\n---\n" document singles.right}
      EOF
    ''
    + lib.concatMapStrings renderOther singles.wrong;
}
