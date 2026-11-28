# Neoperro loader

The static loader page for fosternya.xyz, served by the existing Vercel project `project-tgctb` from this repository's `main` branch.

`public/` contains the complete website. The homepage displays only the Neoperro wordmark and eyes. `/loader` returns raw Lua forwarding the caller's key to the existing FlowAuth loader. No keys, game source, dashboard, API, cron jobs, or release announcements are published by this site.

The supplied starter contains `script_key`, a local `neoperro` settings table and one loader line. It passes the key and table as arguments. Startup handoff, concurrency checks and session handling live in `/loader`.

The hosted loader caches a launcher for the current build in `_G.NeoperroLoader`. Repeating the supplied starter with the same key applies the new table locally without HTTP, recompilation or restarting the runtime. New builds use a separate version entry and fetch the current loader. Legacy `loadstring(game:HttpGet("https://fosternya.xyz/loader"))()` calls still support environment-based keys and tables.

Run `node scripts/build.mjs` to check the loader and assets. The project has no package dependencies. Vercel publishes `public/` using `vercel.json`.

FlowAuth releases are managed separately. Changing this page does not upload or publish a protected script. Use the supplied key-first config starter for local config updates without another download.
