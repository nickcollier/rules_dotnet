"extensions for bzlmod"

load(
    "//dotnet/private/rules/nuget:nuget_repo.bzl",
    "create_nuget_archives",
    "create_nuget_repo",
)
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

def _paket_extension(module_ctx):
    nuget_repos = {}
    all_packages = {}
    for mod in module_ctx.modules:
        for mod_nuget_repo in mod.tags.nuget_repo:
            repo_name = mod_nuget_repo.name
            repo_packages = json.decode(module_ctx.read(mod_nuget_repo.packages_file))

            nuget_repos[repo_name] = {
                "name": repo_name,
                "packages": repo_packages,
            }

            for package in repo_packages:
                package_id = package["id"].lower() + ".v" + package["version"].lower()
                if package_id not in all_packages:
                    all_packages[package_id] = package

    create_nuget_archives(all_packages.values(), True)

    for nuget_repo in nuget_repos.values():
        create_nuget_repo(
            name = nuget_repo["name"],
            packages = nuget_repo["packages"],
        )


paket = module_extension(
    implementation = _paket_extension,
    tag_classes = {
        "nuget_repo": tag_class(attrs = {
            "name": attr.string(
                doc = "The apparent name of the repo. This is needed because in bzlmod, the name attribute becomes the canonical name.",
            ),
            "packages_file": attr.label(
                doc = "Path to the JSON file containing the list of packages to include in this repo.",
            ),
        }),
    },
)
