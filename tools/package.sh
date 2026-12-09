#!/bin/sh
# Build a release tarball from a tag: tools/package.sh v1.2 [output-dir]
#
# Produces KSharp-<tag>.tar.gz and its .sha256. The tarball holds a single
# top-level KSharp/ directory, which is the theme's identity: Omeka S keys a
# theme on its directory name, and it must match the namespace in the theme's
# PHP. tests and tooling are left out through .gitattributes.
#
# The compiled CSS in asset/css is committed, so this needs no Node or Sass
# step: git archive from the tagged commit is the whole build.
set -eu

tag=${1:?usage: tools/package.sh <tag> [output-dir]}
outdir=${2:-dist}
theme=KSharp

# The tag must match config/theme.ini exactly, so the tag carries whatever
# segments the theme uses: this theme is at "1.2", hence v1.2.
case "$tag" in
    v[0-9]*.[0-9]*) ;;
    *) echo "error: tag must look like v1.2, got '$tag'" >&2; exit 1 ;;
esac

cd "$(git rev-parse --show-toplevel)"
commit=$(git rev-parse --verify --quiet "refs/tags/$tag^{commit}") || {
    echo "error: tag '$tag' not found" >&2
    exit 1
}

# The tag must agree with config/theme.ini, which is what Omeka shows and what
# ansible-nix pins.
ini=$(git show "$commit:config/theme.ini")
want=$(printf '%s\n' "$tag" | sed 's/^v//')
have=$(printf '%s\n' "$ini" | sed -n 's/^[[:space:]]*version[[:space:]]*=[[:space:]]*"\{0,1\}\([^"]*\)"\{0,1\}[[:space:]]*$/\1/p')
if [ "$have" != "$want" ]; then
    echo "error: config/theme.ini version is '$have' but tag '$tag' expects '$want'" >&2
    exit 1
fi

mkdir -p "$outdir"
file="$theme-$tag.tar.gz"
git archive --format=tar --prefix="$theme/" "$commit" | gzip -n -9 > "$outdir/$file"
if command -v sha256sum >/dev/null 2>&1; then
    (cd "$outdir" && sha256sum "$file" > "$file.sha256")
else
    (cd "$outdir" && shasum -a 256 "$file" > "$file.sha256")
fi

echo "$outdir/$file"
cat "$outdir/$file.sha256"
