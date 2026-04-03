#! /usr/bin/env bash

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

(
    cd "$SCRIPT_DIR" || exit 1
    cat > BUILD.bazel <<EOF
# GENERATED

package(default_visibility = ["//visibility:public"])

EOF
    bazel query "kind(license_kind, @rules_license//licenses/spdx:*)" | while read -r line; do
        # Extract the license name from the target label
        license_name=$(echo "$line" | sed 's/.*:\(.*\)/\1/')
        # Create an alias for the license
        echo "alias(name = \"$license_name\", actual = \"@rules_license//licenses/spdx:$license_name\")" >> BUILD.bazel
    done
)
