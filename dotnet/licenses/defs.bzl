load(
    "@rules_license//rules:license.bzl",
    _license = "license",
)
load(
    "@rules_license//rules:package_info.bzl",
    _package_info = "package_info",
)

license = _license
package_info = _package_info