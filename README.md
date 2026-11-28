# Neoperro loader

The static loader page for fosternya.xyz, served by the existing Vercel project `project-tgctb` from this repository's `main` branch.

`public/` contains the complete website. The homepage displays only the Neoperro wordmark and eyes. `/loader` returns raw Lua forwarding the caller's key to the existing FlowAuth loader. No keys, game source, dashboard, API, cron jobs, or release announcements are published by this site.

The supplied starter contains `script_key`, `getgenv()['neoperro'] = { ... }`, and exactly `loadstring(game:HttpGet("https://fosternya.xyz/loader"))()` at the bottom. Startup handoff, concurrency checks and session handling live in `/loader`.

Repeating the starter fetches and compiles the small public loader. With the same authorized key and runtime version, it applies the table locally without downloading, hashing, compiling or restarting the protected runtime. The cached `_G.NeoperroLoader` entry remains available for previous argument-passing starters.

The launcher reads a captured executor environment, then script globals, `_G`, and `shared` for configuration. It handles throwing or invalid `getgenv()` results when another configuration source is available. The requested starter itself needs `getgenv`, `game:HttpGet`, and `loadstring`; environment writes must be visible across loaded chunks. If an executor returns isolated views and hides the new table, the loader reports the missing configuration instead of silently using defaults. Such executors need the argument-passing starter. The protected upload also requires `crypt.hash` with SHA-256. Feature availability depends on the runtime's existing capability checks. These conditions prevent a guarantee for every executor; only offline fixtures have been checked.

Run `node scripts/build.mjs` to check the loader and assets. The project has no package dependencies. Vercel publishes `public/` using `vercel.json`.

FlowAuth releases are managed separately. Changing this page does not upload or publish a protected script.
