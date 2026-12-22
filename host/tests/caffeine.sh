#!/bin/sh
# Run inside the built host image:
# podman run --rm --read-only -i --entrypoint /bin/sh IMAGE < host/tests/caffeine.sh
set -eu

# OSTree normalizes timestamps. The extension's content must still match its RPM.
if ! rpm --verify --nomtime gnome-shell-extension-caffeine; then
    printf '%s\n' 'Caffeine RPM verification failed. Installed package:' >&2
    rpm -q gnome-shell-extension-caffeine >&2
    exit 1
fi

shell_version=$(rpm -q --queryformat '%{VERSION}' gnome-shell)
shell_major=${shell_version%%.*}
# Match the whole major component, not just a string prefix.
if ! jq -se --arg shell_major "$shell_major" \
    'length == 1 and (.[0] | type == "object" and (.["shell-version"] |
        type == "array" and
        all(.[]; type == "string") and
        any(.[]; split(".")[0] == $shell_major)))' \
    /usr/share/gnome-shell/extensions/caffeine@patapon.info/metadata.json >/dev/null; then
    printf 'Caffeine metadata check failed for GNOME Shell major %s. Installed packages:\n' "$shell_major" >&2
    rpm -q gnome-shell-extension-caffeine gnome-shell >&2
    exit 1
fi

printf '%s\n' "Packaged Caffeine supports GNOME Shell $shell_major"
