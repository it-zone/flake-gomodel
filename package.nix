{
  lib,
  buildGo127Module,
  fetchFromGitHub,
  nodejs,
  npmHooks,
  fetchNpmDeps,
  nix-update-script,
}:

# go.mod requires Go 1.27.4, which matches the toolchain shipped in nixpkgs
# (go_1_27). No go.mod patching is needed; bump buildGoModule instead when
# upstream requires a newer Go.
buildGo127Module (finalAttrs: {
  pname = "gomodel";
  version = "0.2.11";

  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "ENTERPILOT";
    repo = "GoModel";
    tag = "v${finalAttrs.version}";
    hash = "sha256-1oRlqEsMr7cund2+IQatVPOoS3r742DGMDXgrvn6j7g=";
  };

  vendorHash = "sha256-N6FAwNSawd4yIV7ncLaokx2c+EW/9utZH1LsZVS11GU=";
  npmDeps = fetchNpmDeps {
    src = "${finalAttrs.src}/web/dashboard";
    hash = "sha256-O/ryzCXNhtMrLrzWFRdF0TThV4nDpo3L8DrRWTzDCsY=";
  };

  # paraglide-js plugins are resolved via `./node_modules/...` paths in
  # `project.inlang/settings.json`, so no patchPhase is needed.

  npmRoot = "web/dashboard";
  nativeBuildInputs = [
    nodejs
    npmHooks.npmConfigHook
  ];

  overrideModAttrs = oldAttrs: {
    # Do not add `npmConfigHook` to `goModules`
    nativeBuildInputs = lib.remove npmHooks.npmConfigHook oldAttrs.nativeBuildInputs;
    # Do not run `preBuild` when building `goModules`
    preBuild = null;
  };

  # Tests require network services (Redis, Postgres, etc.)
  doCheck = false;

  preBuild = ''
    npm --prefix="$npmRoot" run build
  '';

  ldflags = [
    "-s"
    "-w"
    "-X github.com/enterpilot/gomodel/internal/version.Version=${finalAttrs.version}"
    "-X github.com/enterpilot/gomodel/internal/version.Commit=v${finalAttrs.version}"
    "-X github.com/enterpilot/gomodel/internal/version.Date=1970-01-01T00:00:00Z"
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Fastest and most resource-efficient AI gateway with caching, cost tracking, budgets, rate limits, virtual models, failover, MCP gateway, plugins and workflows";
    longDescription = ''
      GoModel is an OpenAI- and Anthropic-compatible AI gateway written in Go.
      It is positioned as a faster, leaner alternative to LiteLLM and Portkey,
      with built-in support for many LLM providers, request caching, cost
      tracking, budgets, rate limits, virtual models, automatic failover,
      provider rotation, an MCP gateway, a plugin system, and a Svelte-based
      web dashboard.
    '';
    homepage = "https://github.com/ENTERPILOT/GoModel";
    changelog = "https://github.com/ENTERPILOT/GoModel/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.ser ];
    mainProgram = "gomodel";
  };
})
