# Edge Functions

None yet. MVP 0 established local-stack tooling; current schema work targets the hosted dev project.

When the first Edge Function is added here, the CI workflow runs `deno lint`,
`deno check` and `deno test` against `supabase/functions/**/*.ts`. The legacy
`pnpm check:backend` script has the same conditional step but also starts and
resets a local Docker database; do not use it in the no-Docker Codespace.
