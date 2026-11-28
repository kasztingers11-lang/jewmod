# Neoperro loader

The static loader page for fosternya.xyz, served by the existing Vercel project `project-tgctb` from this repository's `main` branch.

`public/` contains the complete website. The homepage displays only the Neoperro wordmark and eyes. `/loader` returns raw Lua forwarding to the confirmed LuaProtect loader. No keys, game source, dashboard, API, cron jobs, or release announcements are published by this site.

Players set `script_key` locally, then run `loadstring(game:HttpGet("https://fosternya.xyz/loader"))()`.

Run `node scripts/build.mjs` to check the loader and assets. The project has no package dependencies. Vercel publishes `public/` using `vercel.json`.

LuaProtect releases are managed separately. Changing this page does not upload or publish a protected script.
