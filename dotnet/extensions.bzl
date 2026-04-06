"extensions for bzlmod"

load(":repositories.bzl", "dotnet_register_toolchains")

_DEFAULT_NAME = "dotnet"

_ATTRS = {
    "name": attr.string(
        doc = "Base name for generated repositories",
        default = _DEFAULT_NAME,
    ),
    "dotnet_version": attr.string(
        doc = "Version of the .Net SDK",
    ),
}

def _toolchain_extension(module_ctx):
    registrations = {}
    for mod in module_ctx.modules:
        for toolchain in mod.tags.toolchain:
            if toolchain.name in registrations.keys():
                if toolchain.name == _DEFAULT_NAME:
                    # Prioritize the root-most registration of the default dotnet toolchain version and
                    # ignore any further registrations (modules are processed breadth-first)
                    continue
                if toolchain.dotnet_version == registrations[toolchain.name]:
                    # No problem to register a matching toolchain twice
                    continue
                fail("Multiple conflicting toolchains declared for name {} ({} and {})".format(
                    toolchain.name,
                    toolchain.dotnet_version,
                    registrations[toolchain.name],
                ))
            else:
                registrations[toolchain.name] = toolchain.dotnet_version
    for name, dotnet_version in registrations.items():
        dotnet_register_toolchains(
            name = name,
            dotnet_version = dotnet_version,
            register = False,
        )

dotnet = module_extension(
    implementation = _toolchain_extension,
    tag_classes = {
        "toolchain": tag_class(attrs = _ATTRS),
    },
)

def _internal_config_repo_impl(rctx):
    rctx.file("BUILD", """
package(
    default_visibility = [
        "@rules_dotnet//:__subpackages__",
    ]
)
""")

    config_template = """
config = {
    "add_license_metadata": %s,
}
"""
    rctx.file("config.bzl", config_template % (rctx.attr.add_license_metadata))

    return None

_internal_config_repo = repository_rule(
    implementation = _internal_config_repo_impl,
    attrs = {
        "add_license_metadata": attr.bool(),
    },
)


def _config_extension(module_ctx):
    settings = {}
    for mod in module_ctx.modules:
        for tag in mod.tags.setting:
            name = str(tag.name)
            value = str(tag.value)
            if name in settings and value != settings[name]:
                fail("Multiple conflicting settings declared for name {} ({} and {})".format(
                    name,
                    value,
                    settings[name],
                ))
            settings[name] = value

    _internal_config_repo(
        name = "rules_dotnet_internal",
        add_license_metadata = settings.get("add_license_metadata", "false").lower() == "true",
    )

config = module_extension(
    implementation = _config_extension,
    tag_classes = {
        "setting": tag_class(attrs = {
            "name": attr.string(mandatory = True),
            "value": attr.string(mandatory = True),
        }),
    },
)
